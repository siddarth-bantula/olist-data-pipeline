"""Enrich Olist reviews with an LLM: sentiment, topics and an English translation.

Reads distinct review texts that have no answer yet, sends them to OpenAI in batches,
checks every answer, and writes the results to olist.ai.review_enrichment.
Safe to stop and restart: texts that already have an answer are skipped.

Run from the repo root:   python scripts/05_enrich_reviews.py 20
(the number is how many texts to process in this run)
"""
import json
import os
import sys
import time
from concurrent.futures import ThreadPoolExecutor, as_completed
from typing import Literal

import snowflake.connector
from dotenv import load_dotenv
from openai import OpenAI
from pydantic import BaseModel

sys.stdout.reconfigure(encoding="utf-8")  # reviews can contain emojis

# ---------- settings ----------
MODEL = "gpt-6-luna"
BATCH_SIZE = 20
MAX_TEXTS = int(sys.argv[1]) if len(sys.argv) > 1 else 20   # texts to process in this run
MAX_RETRIES = 3
WORKERS = 5   # how many batches are sent to OpenAI at the same time
PRICE_IN_PER_M = 0.125   # input is billed mostly as cache writes
PRICE_OUT_PER_M = 0.50

# ---------- the answer format (the model can only return values from these menus) ----------
Sentiment = Literal["positive", "neutral", "negative", "mixed"]
Topic = Literal[
    "delivery_speed", "delivery_problem", "product_quality", "product_description",
    "order_accuracy", "packaging", "seller_service", "price_value",
    "refund_or_return", "other",
]
TopicSentiment = Literal["positive", "neutral", "negative"]


class TopicMention(BaseModel):
    topic: Topic
    sentiment: TopicSentiment


class ReviewResult(BaseModel):
    id: str
    sentiment: Sentiment
    topics: list[TopicMention]
    english_text: str


class BatchResult(BaseModel):
    results: list[ReviewResult]


SYSTEM_PROMPT = """You are a data annotator for customer reviews from Olist, a Brazilian online marketplace.
Each review is written in Portuguese. For EACH review, return:

- sentiment: the overall sentiment of the review: positive, neutral, negative or mixed.
  Judge the TEXT only; ignore any star rating.
- topics: 0 to 4 topics the review actually talks about, each with its own sentiment
  (positive, neutral or negative) about THAT topic. Choose topics ONLY from this list.
  A topic is a SUBJECT: tag it whether the customer praises it or complains about it.
    delivery_speed      - how fast or slow delivery was (on time, early, late)
    delivery_problem    - package lost, never arrived, damaged in transit, tracking problems
    product_quality     - how good or bad the product is, whether it works
    product_description - whether the product matches its listing or photos (matches or differs)
    order_accuracy      - whether the right items, sizes, colors and quantities arrived (right or wrong/missing)
    packaging           - how the item was packed
    seller_service      - the seller's communication, support or responsiveness
    price_value         - price, value for money
    refund_or_return    - refunds, returns, exchanges, cancellations
    other               - a specific subject that is not in this list
  Each topic appears at most once per review. If nothing specific is mentioned
  (for example "I loved it"), return an empty list.
- english_text: a faithful English translation. Do not summarize, shorten or add anything.

The input is a JSON list of objects with "id" and "text". Return exactly one result for every
input item, copying its "id" exactly."""

# ---------- connections ----------
load_dotenv()
client = OpenAI()
conn = snowflake.connector.connect(
    account=os.environ["SNOWFLAKE_ACCOUNT"],
    user=os.environ["SNOWFLAKE_USER"],
    private_key_file=os.environ["SNOWFLAKE_PRIVATE_KEY_FILE"],
    role=os.environ["SNOWFLAKE_ROLE"],
    warehouse=os.environ["SNOWFLAKE_WAREHOUSE"],
    database=os.environ["SNOWFLAKE_DATABASE"],
)
cur = conn.cursor()

# ---------- 1. which distinct texts still have no answer ----------
cur.execute(f"""
    select r.text_key, min(r.review_text) as review_text
    from olist.staging.int_review_texts as r
    left join olist.ai.review_enrichment as e on e.text_key = r.text_key
    where e.text_key is null
    group by r.text_key
    order by r.text_key
    limit {MAX_TEXTS}
""")
todo = cur.fetchall()
total_batches = (len(todo) + BATCH_SIZE - 1) // BATCH_SIZE
print(f"{len(todo)} texts to enrich in {total_batches} batch(es) with {MODEL}")

tokens_in = tokens_out = rows_saved = failed_batches = batches_done = 0


# ---------- 2. one batch: ask the model, check the answer, retry if needed ----------
# This function runs in a helper thread. It only talks to OpenAI, never to Snowflake.
def enrich_batch(batch):
    text_by_key = dict(batch)
    items = [{"id": key, "text": text} for key, text in batch]
    used_in = used_out = 0

    for attempt in range(1, MAX_RETRIES + 1):
        try:
            response = client.responses.parse(
                model=MODEL,
                instructions=SYSTEM_PROMPT,
                input=json.dumps(items, ensure_ascii=False),
                text_format=BatchResult,
            )
            used_in += response.usage.input_tokens
            used_out += response.usage.output_tokens
            candidate = response.output_parsed.results

            # ---------- 3. check the answer before trusting it ----------
            got_ids = [r.id for r in candidate]
            if len(got_ids) != len(items) or set(got_ids) != set(text_by_key):
                raise ValueError(f"expected {len(items)} ids, got {len(got_ids)} (or ids do not match)")
            if any(len(r.topics) > 4 for r in candidate):
                raise ValueError("a review has more than 4 topics")
            return candidate, text_by_key, used_in, used_out
        except Exception as error:
            print(f"   attempt {attempt} failed: {error}")
            time.sleep(2 * attempt)

    return None, text_by_key, used_in, used_out   # all attempts failed


# ---------- send the batches, WORKERS at a time; save each one as it comes back ----------
batches = [todo[i:i + BATCH_SIZE] for i in range(0, len(todo), BATCH_SIZE)]
pool = ThreadPoolExecutor(max_workers=WORKERS)
try:
    futures = [pool.submit(enrich_batch, b) for b in batches]
    for future in as_completed(futures):
        results, text_by_key, used_in, used_out = future.result()
        tokens_in += used_in
        tokens_out += used_out
        batches_done += 1

        if results is None:
            failed_batches += 1
            print(f"batch {batches_done}/{total_batches} FAILED, skipped (it will be retried on the next run)")
            continue

        # ---------- 4. save the batch: one insert for all rows ----------
        rows = [
            (r.id, text_by_key[r.id], r.sentiment,
             json.dumps(list({t.topic: t.model_dump() for t in r.topics}.values())),  # one entry per topic
             r.english_text, MODEL)
            for r in results
        ]
        placeholders = ",".join(["(%s,%s,%s,%s,%s,%s)"] * len(rows))
        flat_params = [value for row in rows for value in row]
        cur.execute(
            "insert into olist.ai.review_enrichment "
            "(text_key, review_text_pt, sentiment, topics, english_text, model) "
            "select column1, column2, column3, parse_json(column4), column5, column6 "
            f"from values {placeholders}",
            flat_params,
        )
        rows_saved += len(rows)
        print(f"batch {batches_done}/{total_batches} saved ({rows_saved} rows so far)")
except KeyboardInterrupt:
    print("\nStopped by you. Waiting batches are cancelled. Everything saved so far is safe.")
    pool.shutdown(wait=False, cancel_futures=True)
    sys.exit(0)
pool.shutdown()

# ---------- 5. report ----------
cost = tokens_in / 1e6 * PRICE_IN_PER_M + tokens_out / 1e6 * PRICE_OUT_PER_M
print(f"\nDone. saved={rows_saved} failed_batches={failed_batches}")
print(f"Tokens: input={tokens_in} output={tokens_out}  estimated cost=${cost:.4f}")

cur.close()
conn.close()