"""Olist pipeline: check the Snowflake connection, load raw data from S3, then build all dbt models and tests."""
from datetime import datetime

from airflow.sdk import DAG
from airflow.providers.standard.operators.bash import BashOperator

DBT = "cd /opt/dbt/olist && /home/airflow/dbt_venv/bin/dbt"

with DAG(
    dag_id="olist_dbt_pipeline",
    description="Check the Snowflake connection, then run dbt build (models + tests).",
    start_date=datetime(2026, 11, 1),
    schedule=None,
    catchup=False,
    tags=["olist", "dbt"],
) as dag:

    dbt_debug = BashOperator(
        task_id="dbt_debug",
        bash_command=f"{DBT} debug",
    )

    load_raw_from_s3 = BashOperator(
        task_id="load_raw_from_s3",
        bash_command=f"{DBT} run-operation load_raw_from_s3",
    )

    dbt_build = BashOperator(
        task_id="dbt_build",
        bash_command=f"{DBT} build",
    )

    dbt_debug >> load_raw_from_s3 >> dbt_build