"""RAG chatbot, part 1: find the reviews closest in meaning to a question.
"""
import json
import os

import pandas as pd
import snowflake.connector
import streamlit as st
from dotenv import load_dotenv
from openai import OpenAI

# ---------- settings ----------
EMBED_MODEL = "text-embedding-3-small"
TOP_K = 8 # how many reviews to retrieve

CHAT_MODEL = "gpt-6-luna" # the model that writes the answer
MIN_SIMILARITY = 0.25 # below this, the evidence is too weak to answer

load_dotenv()
client = OpenAI()


# ---------- Snowflake connection (opened once, reused) ----------
@st.cache_resource
def get_connection():
    return snowflake.connector.connect(
        account=os.environ["SNOWFLAKE_ACCOUNT"],
        user=os.environ["SNOWFLAKE_USER"],
        private_key_file=os.environ["SNOWFLAKE_PRIVATE_KEY_FILE"],
        role=os.environ["SNOWFLAKE_ROLE"],
        warehouse=os.environ["SNOWFLAKE_WAREHOUSE"],
        database=os.environ["SNOWFLAKE_DATABASE"],
    )


@st.cache_data
def get_categories():
    cur = get_connection().cursor()
    cur.execute("select distinct category_name from olist.marts.dim_products order by 1")
    return ["All"] + [row[0] for row in cur.fetchall()]


# ---------- retrieval: question -> vector -> nearest reviews ----------
def find_reviews(question, category, sentiment):
    # 1. turn the question into a vector (same model as the stored review vectors)
    response = client.embeddings.create(model=EMBED_MODEL, input=[question])
    vector = json.dumps(response.data[0].embedding)

    # 2. ask Snowflake for the closest reviews (one row per distinct text)
    sql = f"""
        with matches as (
            select f.order_id, f.review_score, f.sentiment, f.english_text,
                   vector_cosine_similarity(
                       v.embedding, parse_json(%s)::array::vector(float, 1536)
                   ) as similarity
            from olist.marts.fct_review_enrichment as f
            join olist.ai.review_embeddings as v on v.text_key = f.text_key
            where (%s = 'All' or f.sentiment = %s)
              and (%s = 'All' or exists (
                    select 1
                    from olist.marts.fct_order_items as i
                    join olist.marts.dim_products as p on p.product_id = i.product_id
                    where i.order_id = f.order_id and p.category_name = %s))
            qualify row_number() over (partition by f.text_key order by f.order_id) = 1
        )
        select review_score, sentiment, round(similarity, 3) as similarity, english_text
        from matches
        order by similarity desc
        limit {TOP_K}
    """
    cur = get_connection().cursor()
    cur.execute(sql, (vector, sentiment, sentiment, category, category))
    return pd.DataFrame(cur.fetchall(), columns=["stars", "sentiment", "similarity", "review"])

# ---------- generation: answer using ONLY the retrieved reviews ----------
SYSTEM_PROMPT = """You answer questions about customer reviews of a Brazilian online marketplace.
Use ONLY the numbered reviews provided as evidence. If they do not contain the answer, say so.
Write a short answer (3 to 5 sentences). Refer to reviews by number, like [2], when you use them.
Do not invent facts, numbers or quotes."""


def answer_question(question, results):
    evidence = "\n".join(
        f"[{i + 1}] ({row.stars} stars, {row.sentiment}) {row.review}"
        for i, row in enumerate(results.itertuples())
    )
    response = client.responses.create(
        model=CHAT_MODEL,
        instructions=SYSTEM_PROMPT,
        input=f"Question: {question}\n\nReviews:\n{evidence}",
    )
    return response.output_text

# ---------- the page ----------
st.set_page_config(page_title="Olist Review Assistant", layout="wide")
st.title("Olist Review Assistant")
st.caption(
    "Ask questions about 40,000+ Brazilian e-commerce reviews. "
    "Answers come only from real reviews, which are shown below as evidence."
)

category = st.sidebar.selectbox("Product category", get_categories())
sentiment = st.sidebar.selectbox("Review sentiment", ["All", "positive", "negative", "mixed", "neutral"])

question = st.chat_input("Ask a question about the reviews")
if question:
    st.chat_message("user").write(question)
    with st.spinner("Searching the reviews..."):
        results = find_reviews(question, category, sentiment)
    if results.empty or results["similarity"].max() < MIN_SIMILARITY:
        st.chat_message("assistant").write("I don't have enough evidence in the reviews to answer that.")
    else:
        with st.spinner("Writing the answer..."):
            answer = answer_question(question, results)
        st.chat_message("assistant").write(answer)
        st.subheader(f"Evidence: the {TOP_K} closest reviews")
        results.index = results.index + 1   # numbering now matches [1], [2], ... in the answer
        st.dataframe(results)