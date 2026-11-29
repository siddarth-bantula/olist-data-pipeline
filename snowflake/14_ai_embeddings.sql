-- Output table of the embedding script (scripts/06_embed_reviews.py).
-- One row per DISTINCT review text, identified by text_key (md5 of the text); it joins to
-- olist.ai.review_enrichment on text_key. The vector is the embedding of the ENGLISH text
-- made with OpenAI text-embedding-3-small (1536 numbers per vector).

USE ROLE ACCOUNTADMIN;

CREATE TABLE IF NOT EXISTS olist.ai.review_embeddings (
    text_key     STRING,
    embedding    VECTOR(FLOAT, 1536),
    model        STRING,
    embedded_at  TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

-- Check: expect INSERT, SELECT, TRUNCATE (among others) for DBT_ROLE.
SHOW GRANTS ON TABLE olist.ai.review_embeddings;

-- Quick test of the vector search (needs rows in the table): the 6 texts closest in meaning
-- to the first review.
-- WITH q AS (SELECT text_key, embedding FROM olist.ai.review_embeddings ORDER BY text_key LIMIT 1)
-- SELECT e.english_text, ROUND(VECTOR_COSINE_SIMILARITY(v.embedding, q.embedding), 3) AS similarity
-- FROM olist.ai.review_embeddings v CROSS JOIN q
-- JOIN olist.ai.review_enrichment e ON e.text_key = v.text_key
-- ORDER BY similarity DESC LIMIT 6;