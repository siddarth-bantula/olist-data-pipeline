-- 15_reader_role.sql
-- Read-only role for the text-to-SQL app (app/sql_app.py).
-- olist_reader can use the warehouse and SELECT from the gold schema (olist.marts), nothing else.
-- It is granted to the service user so the app can connect with it. Run as ACCOUNTADMIN,
-- one statement at a time.

USE ROLE ACCOUNTADMIN;

CREATE ROLE IF NOT EXISTS olist_reader;

GRANT USAGE ON WAREHOUSE olist_wh TO ROLE olist_reader;
GRANT USAGE ON DATABASE olist TO ROLE olist_reader;
GRANT USAGE ON SCHEMA olist.marts TO ROLE olist_reader;
GRANT SELECT ON ALL TABLES IN SCHEMA olist.marts TO ROLE olist_reader;
GRANT SELECT ON FUTURE TABLES IN SCHEMA olist.marts TO ROLE olist_reader;

-- The service user the app logs in with (placeholder name, replace with your own service user).
GRANT ROLE olist_reader TO USER olist_dbt_svc;

-- Check: expect USAGE and SELECT privileges only.
SHOW GRANTS TO ROLE olist_reader;
