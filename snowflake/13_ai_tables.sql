-- Output table of the AI enrichment
-- One row per DISTINCT review text, identified by text_key (md5 of the text).
-- topics is an array of objects like {"topic": "delivery_speed", "sentiment": "negative"}.

USE ROLE ACCOUNTADMIN;

CREATE TABLE IF NOT EXISTS olist.ai.review_enrichment (
    text_key        STRING,
    review_text_pt  STRING,
    sentiment       STRING,
    topics          ARRAY,
    english_text    STRING,
    model           STRING,
    enriched_at     TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

SHOW GRANTS ON TABLE olist.ai.review_enrichment;