"""Create embeddings (vectors) for the English review texts and store them in Snowflake.

Reads English texts from olist.ai.review_enrichment that have no vector yet, sends them to
OpenAI in batches, checks every answer, and writes the vectors to olist.ai.review_embeddings.
Safe to stop and restart: texts that already have a vector are skipped."""

import json
import os
import sys
import time

import snowflake.connector
from dotenv import load_dotenv
from openai import OpenAI

# ---------- settings ----------
MODEL = "text-embedding-3-small"
DIMENSIONS = 1536          # numbers per vector for this model (must match the table)
BATCH_SIZE = 100           # texts per OpenAI call
INSERT_CHUNK = 25          # rows per Snowflake insert (one statement holds about 1 MB of text)
MAX_TEXTS = int(sys.argv[1]) if len(sys.argv) > 1 else 20   # texts to process in this run
MAX_RETRIES = 3
PRICE_PER_M = 0.02         # dollars per 1M tokens for text-embedding-3-small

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

# ---------- 1. which English texts still have no vector ----------
cur.execute(f"""
    select e.text_key, e.english_text
    from olist.ai.review_enrichment as e
    left join olist.ai.review_embeddings as v on v.text_key = e.text_key
    where v.text_key is null
      and trim(e.english_text) <> ''
    order by e.text_key
    limit {MAX_TEXTS}
""")
todo = cur.fetchall()
total_batches = (len(todo) + BATCH_SIZE - 1) // BATCH_SIZE
print(f"{len(todo)} texts to embed in {total_batches} batch(es) with {MODEL}")

tokens = rows_saved = failed_batches = 0

# ---------- 2. send the texts in batches ----------
for start in range(0, len(todo), BATCH_SIZE):
    batch = todo[start:start + BATCH_SIZE]
    vectors = None

    for attempt in range(1, MAX_RETRIES + 1):
        try:
            response = client.embeddings.create(model=MODEL, input=[text for _, text in batch])
            tokens += response.usage.total_tokens
            ordered = sorted(response.data, key=lambda item: item.index)

            # ---------- 3. check the answer before trusting it ----------
            if len(ordered) != len(batch) or any(len(item.embedding) != DIMENSIONS for item in ordered):
                raise ValueError("wrong number of vectors or wrong vector size")
            vectors = [item.embedding for item in ordered]
            break
        except Exception as error:
            print(f"   attempt {attempt} failed: {error}")
            time.sleep(2 * attempt)

    if vectors is None:
        failed_batches += 1
        print(f"batch {start // BATCH_SIZE + 1}/{total_batches} FAILED, skipped (it will be retried on the next run)")
        continue

    # ---------- 4. save the batch in small inserts ----------
    rows = [
        (key, json.dumps([round(number, 6) for number in vector]), MODEL)
        for (key, _), vector in zip(batch, vectors)
    ]
    for i in range(0, len(rows), INSERT_CHUNK):
        chunk = rows[i:i + INSERT_CHUNK]
        placeholders = ",".join(["(%s,%s,%s)"] * len(chunk))
        flat_params = [value for row in chunk for value in row]
        cur.execute(
            "insert into olist.ai.review_embeddings (text_key, embedding, model) "
            f"select column1, parse_json(column2)::array::vector(float, {DIMENSIONS}), column3 "
            f"from values {placeholders}",
            flat_params,
        )
    rows_saved += len(rows)
    print(f"batch {start // BATCH_SIZE + 1}/{total_batches} saved ({rows_saved} rows so far)")

# ---------- 5. report ----------
cost = tokens / 1e6 * PRICE_PER_M
print(f"\nDone. saved={rows_saved} failed_batches={failed_batches}")
print(f"Tokens: {tokens}  estimated cost=${cost:.5f}")

cur.close()
conn.close()