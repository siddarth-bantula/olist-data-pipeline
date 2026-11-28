-- Secure connection from Snowflake to S3 (no AWS access keys anywhere).
-- Order of work:
--   1. In AWS: create the IAM policy (see aws/olist-s3-read-policy.json).
--   2. In AWS: create the IAM role with a placeholder trust policy, attach the policy.
--   3. Here: create the integration using the role ARN (this script).
--   4. Here: DESCRIBE the integration and copy two values.
--   5. In AWS: update the role's trust policy with those two values

USE ROLE ACCOUNTADMIN;

CREATE OR REPLACE STORAGE INTEGRATION olist_s3_int
  TYPE = EXTERNAL_STAGE
  STORAGE_PROVIDER = 'S3'
  ENABLED = TRUE
  STORAGE_AWS_ROLE_ARN = '<role_arn>'
  STORAGE_ALLOWED_LOCATIONS = ('s3://<bucket-name>/raw/');

DESCRIBE INTEGRATION olist_s3_int;