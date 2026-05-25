{#
    Operational macro: reports dbt-attributable spend on Snowflake over the last
    7 days, broken down by model. Reads the QUERY_TAG that `tag_session()`
    sets on each invocation.

    Invocation:
        dbt run-operation dbt_spend_last_7d

    Requirements:
        - Snowflake target
        - Role with access to SNOWFLAKE.ACCOUNT_USAGE.QUERY_HISTORY
        - tag_session() has been running for at least 7 days

    Not implemented for BigQuery / Databricks — those use job labels and tags
    respectively; the equivalent query goes against INFORMATION_SCHEMA.JOBS
    (BQ) or system.compute.warehouse_events (Databricks).
#}

{% macro dbt_spend_last_7d() %}

    {% if target.type != 'snowflake' %}
        {{ log("dbt_spend_last_7d is Snowflake-only. Skipping on " ~ target.type, info=true) }}
        {% do return(none) %}
    {% endif %}

    {% set q %}
        with dbt_queries as (
            select
                try_parse_json(query_tag):dbt_project::string  as dbt_project,
                try_parse_json(query_tag):invocation_id::string as invocation_id,
                warehouse_size,
                total_elapsed_time / 1000.0                     as elapsed_seconds,
                credits_used_cloud_services,
                start_time
            from snowflake.account_usage.query_history
            where start_time >= dateadd('day', -7, current_timestamp)
              and query_tag like '%"dbt_project"%'
        )

        select
            dbt_project,
            count(*)                                  as queries,
            count(distinct invocation_id)             as invocations,
            round(sum(elapsed_seconds) / 3600, 2)     as warehouse_hours,
            round(sum(credits_used_cloud_services), 4) as cloud_credits
        from dbt_queries
        group by dbt_project
        order by warehouse_hours desc
    {% endset %}

    {% if execute %}
        {% set results = run_query(q) %}
        {{ log("─── dbt spend, last 7 days ───", info=true) }}
        {% for row in results.rows %}
            {{ log(row, info=true) }}
        {% endfor %}
    {% endif %}

{% endmacro %}
