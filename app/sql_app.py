"""Text-to-SQL app: ask a question in plain English, get SQL, run it read-only.
"""
import os
import re

import pandas as pd
import snowflake.connector
import streamlit as st
from dotenv import load_dotenv
from openai import OpenAI

# ---------- settings ----------
CHAT_MODEL = "gpt-6-luna"
MAX_ROWS = 200

# The cheat sheet: the only tables the assistant may use, with a plain description each.
# Column names are NOT written here: they are read from Snowflake, so they are always correct.
TABLES = {
    "mart_daily_revenue": "One row per purchase day: orders, revenue and freight. Revenue excludes canceled and unavailable orders.",
    "mart_seller_performance": "One row per seller that made sales: revenue, freight, items sold, average review score, share of late deliveries.",
    "mart_delivery_performance": "One row per customer state and month, delivered orders only: delivery days and late deliveries.",
    "mart_review_insights": "One row per product category and purchase month: review counts by AI sentiment, average stars, share negative, and hidden complaints (4 or 5 stars but a negative or mixed text).",
    "mart_topic_insights": "One row per product category, review topic and topic sentiment: number of mentions and share of the category's reviews.",
    "fct_review_enrichment": "One row per order with a written review: stars, AI sentiment, English review text, delivery days, late flag, order status, purchase date.",
}

SYSTEM_PROMPT = """You are a Snowflake SQL expert for an e-commerce analytics warehouse (Olist, a Brazilian marketplace, orders from 2016 to 2018).
Write ONE read-only SELECT query that answers the user's question.

Rules:
- Use only the tables and columns listed below, always with full names such as olist.marts.mart_daily_revenue.
- Use Snowflake SQL syntax.
- Revenue means the sum of item prices on orders that are not canceled or unavailable; the revenue marts already apply this. Freight is a separate amount.
- Columns whose name starts with share_ are fractions between 0 and 1 (0.46 means 46 percent).
- AI sentiment values: positive, neutral, negative, mixed. Topic sentiment values: positive, neutral, negative.
- Topic values: delivery_speed, delivery_problem, product_quality, product_description, order_accuracy, packaging, seller_service, price_value, refund_or_return, other.
- Category names are English with underscores, for example office_furniture or bed_bath_table.
- Return at most 200 rows. Add ORDER BY and LIMIT when the question asks for a top N.
- Output ONLY the SQL: no explanation and no markdown fences.
- If the question cannot be answered from these tables, return exactly: SELECT 'I cannot answer that from the available tables' AS message
"""

load_dotenv()
client = OpenAI()


# ---------- Snowflake connection: always the READ-ONLY role ----------
@st.cache_resource
def get_connection():
    return snowflake.connector.connect(
        account=os.environ["SNOWFLAKE_ACCOUNT"],
        user=os.environ["SNOWFLAKE_USER"],
        private_key_file=os.environ["SNOWFLAKE_PRIVATE_KEY_FILE"],
        role="olist_reader",                      # fixed on purpose, not read from .env
        warehouse=os.environ["SNOWFLAKE_WAREHOUSE"],
        database=os.environ["SNOWFLAKE_DATABASE"],
        session_parameters={"STATEMENT_TIMEOUT_IN_SECONDS": 60},
    )


# ---------- the cheat sheet text: descriptions + real column names from Snowflake ----------
@st.cache_data
def build_schema_text():
    names = ", ".join(f"'{table.upper()}'" for table in TABLES)
    cur = get_connection().cursor()
    cur.execute(f"""
        select table_name, column_name, data_type
        from olist.information_schema.columns
        where table_schema = 'MARTS' and table_name in ({names})
        order by table_name, ordinal_position
    """)
    columns = {}
    for table, column, data_type in cur.fetchall():
        columns.setdefault(table.lower(), []).append(f"{column.lower()} ({data_type.lower()})")
    return "\n\n".join(
        f"Table olist.marts.{table}: {description}\nColumns: {', '.join(columns[table])}"
        for table, description in TABLES.items()
    )


# ---------- 1. question -> SQL ----------
def generate_sql(question):
    response = client.responses.create(
        model=CHAT_MODEL,
        instructions=SYSTEM_PROMPT + "\n" + build_schema_text(),
        input=question,
    )
    sql = response.output_text.strip()
    sql = re.sub(r"^```(?:sql)?|```$", "", sql, flags=re.MULTILINE).strip()   # remove fences if any
    return sql.rstrip(";")


# ---------- 2. safety check (the read-only role is the real guarantee; this is a second layer) ----------
def check_sql(sql):
    lowered = sql.lower()
    if ";" in sql:
        raise ValueError("Only one statement is allowed.")
    if not re.match(r"^(select|with)\b", lowered):
        raise ValueError("Only SELECT queries are allowed.")
    if re.search(r"\b(insert|update|delete|merge|drop|alter|create|truncate|grant|revoke)\b", lowered):
        raise ValueError("This query contains a forbidden keyword.")


# ---------- 3. run it ----------
def run_sql(sql):
    cur = get_connection().cursor()
    cur.execute(sql)
    rows = cur.fetchmany(MAX_ROWS)
    return pd.DataFrame(rows, columns=[column[0].lower() for column in cur.description])

# ---------- 4. if the query failed, ask the model to fix it (once) ----------
def fix_sql(question, bad_sql, error):
    response = client.responses.create(
        model=CHAT_MODEL,
        instructions=SYSTEM_PROMPT + "\n" + build_schema_text(),
        input=(
            f"Question: {question}\n\nThis query failed:\n{bad_sql}\n\n"
            f"Snowflake error: {error}\n\nWrite a corrected query."
        ),
    )
    sql = response.output_text.strip()
    sql = re.sub(r"^```(?:sql)?|```$", "", sql, flags=re.MULTILINE).strip()
    return sql.rstrip(";")

# ---------- the page ----------
st.set_page_config(page_title="Olist SQL Assistant", layout="wide")
st.title("Olist SQL Assistant")
st.caption(
    "Ask a business question in plain English. The app writes the SQL, runs it read-only "
    "on the gold tables, and shows you the query it used."
)

with st.sidebar:
    st.markdown("**Tables the assistant can see**")
    for table, description in TABLES.items():
        st.markdown(f"- `{table}`: {description}")

question = st.chat_input("Ask a question about orders, revenue, delivery or reviews")
if question:
    st.chat_message("user").write(question)
    with st.spinner("Writing the SQL..."):
        sql = generate_sql(question)
    st.chat_message("assistant").write("Here is the query I wrote:")
    st.code(sql, language="sql")
    try:
        check_sql(sql)
        with st.spinner("Running it..."):
            try:
                result = run_sql(sql)
            except Exception as first_error:
                st.warning(f"The first query failed ({first_error}). Asking the model to fix it...")
                sql = fix_sql(question, sql, first_error)
                st.code(sql, language="sql")
                check_sql(sql)
                result = run_sql(sql)
        result.index = result.index + 1
        st.dataframe(result)
        st.caption(f"{len(result)} rows (maximum {MAX_ROWS} shown)")
    except Exception as error:
        st.error(f"The query failed: {error}")