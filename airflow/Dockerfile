# Custom Airflow image: the official image plus dbt in its own virtual environment.
FROM apache/airflow:3.4.0

# dbt gets its own venv so its packages can never clash with Airflow's.
# Versions are pinned to match the ones used on the local PC.
RUN python -m venv /home/airflow/dbt_venv \
 && /home/airflow/dbt_venv/bin/pip install --no-cache-dir \
      "dbt-core==1.12.7" \
      "dbt-snowflake==1.12.5"