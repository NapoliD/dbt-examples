{#
    Operational macro: prints row counts + last-built timestamps for each
    of the four incremental strategy models. Run after `dbt build` to compare.

    Invocation:
        dbt run-operation benchmark_strategies
#}

{% macro benchmark_strategies() %}

    {% set models = [
        'events_append',
        'events_merge',
        'events_insert_overwrite',
        'events_microbatch'
    ] %}

    {% for m in models %}
        {% set q %}
            select
                '{{ m }}'                   as model_name,
                count(*)                    as row_count,
                min(event_date)             as min_event_date,
                max(event_date)             as max_event_date
            from {{ ref(m) }}
        {% endset %}

        {% if execute %}
            {% set results = run_query(q) %}
            {{ log(results.rows[0], info=true) }}
        {% endif %}
    {% endfor %}

{% endmacro %}
