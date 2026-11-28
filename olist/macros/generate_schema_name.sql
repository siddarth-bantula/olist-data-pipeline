{% macro generate_schema_name(custom_schema_name, node) -%}

    {#- If a model sets no custom schema, use the profile's default schema -#}
    {%- if custom_schema_name is none -%}
        {{ target.schema }}

    {#- Otherwise use the custom schema name exactly as written (no prefix) -#}
    {%- else -%}
        {{ custom_schema_name | trim }}

    {%- endif -%}

{%- endmacro %}