-- A service user for programs (dbt, Airflow and Python scripts)

USE ROLE ACCOUNTADMIN;

-- Needs single-line public key printed by 02_generate_key.py
CREATE USER IF NOT EXISTS olist_dbt_svc
  TYPE = SERVICE
  DEFAULT_ROLE = dbt_role
  DEFAULT_WAREHOUSE = olist_wh
  RSA_PUBLIC_KEY = '<single-line public key>';

-- Setting a default role does not grant it; grant it explicitly.
GRANT ROLE dbt_role TO USER olist_dbt_svc;

-- Check: TYPE should be SERVICE and RSA_PUBLIC_KEY_FP should show a SHA256 fingerprint.
DESCRIBE USER olist_dbt_svc;

-- Full account identifier for dbt (ORGNAME-ACCOUNTNAME)
SELECT CURRENT_ORGANIZATION_NAME() || '-' || CURRENT_ACCOUNT_NAME();
