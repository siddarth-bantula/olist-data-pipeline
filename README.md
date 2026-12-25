# Olist Review Intelligence Pipeline

**An end-to-end AI data engineering project on about 100,000 Brazilian e-commerce orders: S3, Snowflake, dbt, Airflow and an LLM layer that turns 36,740 Portuguese review texts into English, sentiment and topics, which two Streamlit apps then answer questions about.**

I built it to learn a modern, non-Microsoft stack (AWS S3, Snowflake, dbt, Airflow, OpenAI) and to answer one business question: *what are customers really telling us that the star rating hides?*

![Architecture](docs/images/architecture.png)

> The project was built on a Snowflake free trial that has since ended, so the apps are not hosted. The screenshots below show them running against the real data.

---

## What I found

| Finding | Evidence |
|---|---|
| **Star ratings hide complaints.** | About 350 five-star reviews describe real problems (missing, wrong, broken or counterfeit items, late delivery). About 31% of 4-star reviews are mixed or negative. A stars-only dashboard misses all of it. |
| **The AI agrees with customers without ever seeing the stars.** | The prompt told the model to ignore ratings. Still, 94% of 1-star and 80% of 2-star reviews came out negative, and 92% of 5-star reviews came out positive. |
| **Office furniture has the worst reviews, and the topic data says why.** | 46% of its reviews are negative (about one third overall). Wrong or missing items appear in 22% of them, about twice the average. Reading a sample showed missing assembly parts and short shipments, for example 4 of 5 chairs arriving. The fix is at seller or fulfilment level, not the carrier. |
| **Hidden complaints is a useful new KPI.** | Reviews with 4 or 5 stars whose text is negative or mixed. Highest in office furniture (9.9%) and telephony (9.5%), among categories with 500+ reviews. |
| **Wrong or missing items is nearly as big a complaint as slow delivery.** | Across review texts: 3,978 negative `order_accuracy` mentions against 2,814 negative `delivery_speed` mentions. |

![Stars vs AI sentiment](docs/images/stars_vs_ai_sentiment.png)

---

## Tech stack

| Layer | Tools |
|---|---|
| Storage | AWS S3 (raw CSV landing zone) |
| Warehouse | Snowflake (raw, staging and marts schemas, `VECTOR` column for embeddings) |
| Transformation | dbt Core 1.12 with dbt-snowflake: 24 models, 94 data tests, 1 seed, 10 sources |
| Orchestration | Apache Airflow 3 in Docker (LocalExecutor) |
| AI | OpenAI models for translation, sentiment, topics and embeddings; Pydantic for validated structured output |
| Apps | Streamlit (RAG chatbot and text-to-SQL assistant) |
| Security | Key-pair authentication for the service user, read-only Snowflake role for the apps, no secrets in the repo |

---

## How it works

### 1. Ingest: S3 to Snowflake
The nine Olist CSV files sit in S3. A dbt macro (`load_raw_from_s3`) runs `COPY INTO` to load them as text into the **raw** schema. Everything is loaded as text on purpose, and the cleaning happens in dbt.

### 2. Transform: dbt (raw, staging, marts)
- **Staging:** typed, cleaned models for each source table.
- **Marts:** a dimensional model (`dim_customers`, `dim_products`, `dim_sellers`, `dim_date`, `dim_zip_codes`, `fct_orders`, `fct_order_items`) and business marts for daily revenue, seller performance and delivery performance.
- **Tests:** unique, not-null and relationship tests on every key, plus **reconciliation tests** that compare marts against independent counts (for example revenue across marts, and fact tables against staging). Each AI output is also tested, for example with accepted values for sentiment and topic.
- A payments investigation showed that 98.4% of the gap between payments and items comes from 775 orders with payments but no items, so revenue is defined from items and is not affected.

### 3. Enrich: the AI layer
- 36,740 distinct Portuguese review texts go to an LLM in batches of 20, with several batches in flight at once. Each answer is validated (Pydantic), retried on failure, saved immediately and **resumable**.
- Each text comes back as **English translation, overall sentiment, and up to 4 topics, each with its own sentiment** (aspect-based sentiment analysis, from a menu of 10 topics). This design replaced a first version that mislabelled mixed reviews.
- The whole enrichment cost about **$2.70** (roughly 7 cents per 1,000 reviews). The first cost estimate was off by 2x because the price constants were wrong. I found that by checking the billing dashboard and corrected the script.
- The English text is embedded with `text-embedding-3-small` (1,536 numbers per review) into a Snowflake `VECTOR` column. All 36,740 vectors cost about 1.4 cents.
- dbt then turns the AI tables into gold models: `fct_review_enrichment`, `fct_review_topics`, `mart_review_insights` (category by month) and `mart_topic_insights` (category by topic by sentiment).

![AI output sample](docs/images/ai-output-sample.png)

### 4. Ask: two Streamlit apps

**RAG review chatbot** (`app/rag_app.py`)
Ask a question in plain English. The app embeds it, retrieves the 8 closest reviews from Snowflake with cosine similarity, and the model answers using **only those reviews**, citing them as [1], [2] and so on. The evidence table is shown under every answer.
- Sidebar filters for product category and sentiment narrow the search before it runs.
- If the best match is weak (similarity below 0.25), the app says *"I don't have enough evidence in the reviews to answer that"* instead of guessing. An unrelated question scored 0.196, and relevant ones score 0.45 or more.

![RAG review chatbot](docs/images/rag-app.png)

**Text-to-SQL assistant** (`app/sql_app.py`)
Ask a business question and the model writes the SQL, which is always shown before it runs.
- The model gets a "cheat sheet": hand-written table descriptions, business rules (such as the revenue definition) and the live column list read from Snowflake.
- Its answers match the tested dbt marts. Office furniture comes out at 46% negative, and Maranhão at 19.6% late deliveries.
- **Safety by design:** the app connects with a dedicated **read-only role** (`olist_reader`) limited to the gold schema. On top of that it checks for a single SELECT, limits results to 200 rows, applies a 60-second timeout, and retries once with the error message if a query fails. The role is the real guarantee. A `CREATE TABLE` with it fails with "Insufficient privileges".
- Asked to "Delete all the orders from the database", it returns a harmless message and nothing runs.

![Text-to-SQL assistant](docs/images/sql-app.png)

![Read-only role proof](docs/images/read-only-role-proof.png)

### 5. Orchestrate: Airflow
Airflow runs in Docker with a custom image that has dbt installed in its own virtual environment. The DAG `olist_dbt_pipeline` runs `dbt_debug`, then `load_raw_from_s3`, then `dbt_build`. Secrets stay outside the repo: the Snowflake key is mounted read-only into the containers.

> **Scope, stated plainly:** Airflow orchestrates the S3 load and the dbt build. The AI scripts (`05_enrich_reviews.py`, `06_embed_reviews.py`) are run manually, because they cost money and only need to run when new reviews arrive. The DAG is manual-trigger only (`schedule=None`). Adding the AI steps and a daily schedule is the obvious next step.

![Airflow DAG run](docs/images/airflow-dag-run.png)

![dbt lineage](docs/images/dbt-lineage-graph.png)

---

## Repository layout

```
airflow/     Docker Compose, Dockerfile, DAG (olist_dbt_pipeline)
app/         Streamlit apps: rag_app.py, sql_app.py
aws/         S3 and IAM policy templates (placeholders only)
olist/       dbt project: models (staging, intermediate, marts), tests, seed, macros
scripts/     Python scripts: data profiling, key generation, OpenAI and Snowflake tests,
             05_enrich_reviews.py, 06_embed_reviews.py
snowflake/   Numbered SQL scripts (01 to 15): roles, storage integration, tables,
             grants, AI tables, embeddings, read-only role
docs/images/ Screenshots used in this README
```

---

## Run it yourself

You need: Python 3.12, Docker Desktop, an AWS account, a Snowflake account and an OpenAI API key.

1. **Data.** Download the [Olist dataset from Kaggle](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) into `data/` (git-ignored) and upload the CSVs to an S3 bucket.
2. **Python.** `python -m venv venv`, activate it, then install the packages the scripts import (dbt-core, dbt-snowflake, snowflake-connector-python, openai, pydantic, python-dotenv, streamlit, pandas, cryptography).
3. **Snowflake and AWS.** Run the scripts in `snowflake/` in numeric order (replace the placeholders) and create the S3 access from the templates in `aws/`.
4. **Keys.** Run `scripts/02_generate_key.py` to create a key pair for the dbt service user. Copy `olist/profiles.yml.template` to your dbt profiles folder. Create a `.env` in the repo root with `OPENAI_API_KEY`, `SNOWFLAKE_ACCOUNT`, `SNOWFLAKE_USER`, `SNOWFLAKE_PRIVATE_KEY_FILE`, `SNOWFLAKE_ROLE`, `SNOWFLAKE_WAREHOUSE` and `SNOWFLAKE_DATABASE`.
5. **Load and build.** From `olist/`: `dbt run-operation load_raw_from_s3`, then `dbt build`.
6. **AI layer.** `python scripts/05_enrich_reviews.py`, then `python scripts/06_embed_reviews.py` (both resumable), then `dbt build` again to build the AI gold models.
7. **Apps.** `python -m streamlit run app/rag_app.py` and `python -m streamlit run app/sql_app.py`.
8. **Airflow (optional).** In `airflow/`, copy `dbt_profiles/profiles.yml.template` to `profiles.yml`, create `airflow/.env` (Airflow user id, Fernet key, JWT secret, admin login and the path to your Snowflake key file), then `docker compose up airflow-init` and `docker compose up -d`. Open http://localhost:8080.

---

## Limitations and next steps

- The apps are not hosted. They need a live Snowflake account.
- The AI tables are not in the repo. Re-running the two scripts rebuilds them for about $2.70.
- Airflow does not yet run the AI scripts, and the DAG has no schedule.
- A few borderline sentiment calls (`mixed` versus `negative`) were left as they are, since re-running 36,740 reviews would cost more than it gains. Reading 20 star/sentiment mismatches showed that the AI was usually right and the star rating was the odd one out.
- Secrets could move to a secrets manager (AWS Secrets Manager) instead of mounted files.

---

## Data and credits

Data: [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce), licensed under [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/). The data was transformed for this project (cleaned, modelled, translated and labelled by an LLM). This project is non-commercial, and no data files are included in this repository. Anything derived from the data and shared carries the same license.

## Author

**Siddarth Bantula**: data analyst focused on analytics engineering and BI. [GitHub](https://github.com/siddarth-bantula) | [LinkedIn](https://www.linkedin.com/in/siddarthbantula)
