{#
    Stamps every query in the current dbt invocation with metadata:
      - dbt_project, target, invocation_id, cost_center, run_started_at.
    Snowflake reads QUERY_TAG; BigQuery reads job labels; Databricks reads tags.

    Why bother:
      Without query tagging, the warehouse bill shows "$8,000 last month" with
      no way to attribute it to dbt vs. ad-hoc queries vs. BI. With tagging,
      you can split spend by project / model / invocation in seconds.
#}

{% macro tag_session() %}

    {% if target.type == 'snowflake' %}

        {% set tag %}
            {
                "dbt_project": "{{ project_name }}",
                "target": "{{ target.name }}",
                "invocation_id": "{{ invocation_id }}",
                "cost_center": "{{ var('cost_center', 'unknown') }}",
                "run_started_at": "{{ run_started_at }}"
            }
        {% endset %}

        {% call statement('set_query_tag', auto_begin=False) %}
            alter session set query_tag = '{{ tag | trim }}'
        {% endcall %}

        {{ log("Snowflake QUERY_TAG set for invocation " ~ invocation_id, info=true) }}

    {% elif target.type == 'bigquery' %}

        {# BigQuery uses job labels — set via the +labels: model config or per-query #}
        {{ log("On BigQuery, set labels in model config — example in models/", info=true) }}

    {% elif target.type == 'databricks' %}

        {% call statement('set_session_tag', auto_begin=False) %}
            set spark.databricks.cluster.profile = '{{ invocation_id }}'
        {% endcall %}

    {% else %}

        {{ log("Session tagging skipped — target " ~ target.type ~ " does not support it", info=true) }}

    {% endif %}

{% endmacro %}
