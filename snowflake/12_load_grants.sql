-- Lets dbt_role run COPY INTO from the S3 stage. Used by the dbt macro load_raw_from_s3,
-- which Airflow runs before dbt build.
-- Why: dbt_role already has INSERT and TRUNCATE on the raw tables through the future grants
-- in 02_roles.sql, but the stage and the file format were created afterwards by ACCOUNTADMIN,
-- so they need explicit grants.

USE ROLE ACCOUNTADMIN;

GRANT USAGE ON FILE FORMAT olist.raw.csv_format TO ROLE dbt_role;
GRANT USAGE ON STAGE olist.raw.olist_raw_stage TO ROLE dbt_role;

-- Checks: expect USAGE for DBT_ROLE on the file format and the stage,
-- and INSERT (among other privileges) for DBT_ROLE on the raw tables.
SHOW GRANTS ON FILE FORMAT olist.raw.csv_format;
SHOW GRANTS ON STAGE olist.raw.olist_raw_stage;
SHOW GRANTS ON TABLE olist.raw.orders;