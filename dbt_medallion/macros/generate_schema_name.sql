{#
    Custom schema naming: in prod, respect the schema configured per-folder
    (raw / staging / marts / snapshots). In dev, prefix with the developer's
    name to avoid stepping on each other's toes.

    Standard dbt convention — every team that runs dbt in production ends up
    writing some variant of this macro.
#}

{% macro generate_schema_name(custom_schema_name, node) -%}

    {%- set default_schema = target.schema -%}

    {%- if target.name == 'prod' -%}

        {%- if custom_schema_name is none -%}
            {{ default_schema }}
        {%- else -%}
            {{ custom_schema_name | trim }}
        {%- endif -%}

    {%- else -%}

        {%- if custom_schema_name is none -%}
            {{ default_schema }}
        {%- else -%}
            {{ default_schema }}_{{ custom_schema_name | trim }}
        {%- endif -%}

    {%- endif -%}

{%- endmacro %}
