-- File format: tells Snowflake how to read our CSV files.
-- Stage: a named pointer to the S3 location, using the storage integration.

USE ROLE ACCOUNTADMIN;

CREATE OR REPLACE FILE FORMAT olist.raw.csv_format
  TYPE = CSV
  FIELD_DELIMITER = ','
  FIELD_OPTIONALLY_ENCLOSED_BY = '"'   -- review messages are free text with commas/line breaks inside quotes
  SKIP_HEADER = 1
  EMPTY_FIELD_AS_NULL = TRUE
  NULL_IF = ('')
  TRIM_SPACE = FALSE
  ERROR_ON_COLUMN_COUNT_MISMATCH = TRUE;

SHOW FILE FORMATS IN SCHEMA olist.raw;

CREATE OR REPLACE STAGE olist.raw.olist_raw_stage
  STORAGE_INTEGRATION = olist_s3_int
  URL = 's3://<your-bucket-name>/raw/'
  FILE_FORMAT = olist.raw.csv_format;
  
-- Test
LIST @olist.raw.olist_raw_stage;
