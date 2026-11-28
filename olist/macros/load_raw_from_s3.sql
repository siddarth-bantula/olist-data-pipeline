{# Loads the 9 raw tables from the S3 stage.
   Each table reads from the S3 folder with the same name.
   COPY INTO remembers which files it already loaded, so running this again only
   loads NEW files and never creates duplicates.
   ON_ERROR = CONTINUE keeps the raw layer flowing
   the result rows below show how many rows were parsed and loaded.
   Run with: dbt run-operation load_raw_from_s3 #}

{% macro load_raw_from_s3() %}

    {% set tables = [
        'category_translation', 'sellers', 'products', 'customers', 'orders',
        'order_items', 'order_payments', 'order_reviews', 'geolocation'
    ] %}

    {% for table in tables %}

        {% set copy_sql %}
            copy into olist.raw.{{ table }}
            from @olist.raw.olist_raw_stage/{{ table }}/
            file_format = (format_name = 'olist.raw.csv_format')
            on_error = continue
        {% endset %}

        {{ log('Loading raw.' ~ table, info=True) }}
        {% set results = run_query(copy_sql) %}

        {% for row in results.rows %}
            {{ log('   ' ~ row.values() | join(' | '), info=True) }}
        {% endfor %}

    {% endfor %}

{% endmacro %}