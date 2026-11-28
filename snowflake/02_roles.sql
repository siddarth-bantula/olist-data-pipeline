USE ROLE ACCOUNTADMIN;

CREATE ROLE IF NOT EXISTS dbt_role;

-- Compute access
GRANT USAGE, OPERATE ON WAREHOUSE olist_wh TO ROLE dbt_role;

-- Full control of the olist database and its schemas
GRANT ALL PRIVILEGES ON DATABASE olist TO ROLE dbt_role;
GRANT ALL PRIVILEGES ON ALL SCHEMAS IN DATABASE olist TO ROLE dbt_role;

-- Future objects
GRANT ALL PRIVILEGES ON FUTURE TABLES IN DATABASE olist TO ROLE dbt_role;
GRANT ALL PRIVILEGES ON FUTURE VIEWS IN DATABASE olist TO ROLE dbt_role;

-- Give the role to your user
GRANT ROLE dbt_role TO USER "<snowflake_username>";

-- Checks
SHOW GRANTS TO ROLE dbt_role;
SHOW FUTURE GRANTS IN DATABASE olist;
SHOW GRANTS OF ROLE dbt_role;
