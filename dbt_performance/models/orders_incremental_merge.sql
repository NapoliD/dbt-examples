{{
    config(
        materialized='incremental',
        unique_key='order_id',
        incremental_strategy='merge',
        snowflake_warehouse='TRANSFORMING_M',
        cluster_by=['order_date'],
        on_schema_change='append_new_columns',
    )
}}

-- ─── PATTERN: incremental merge with schema-change handling ──────────────────
-- WHEN: medium-frequency batch loads (hourly / daily) on append-mostly tables.
--
-- KEY KNOBS FOR COST/PERF:
--   1. on_schema_change='append_new_columns'
--      Adding a column upstream won't break the build.
--   2. snowflake_warehouse='TRANSFORMING_M'
--      Bigger warehouse for the heavier merge — auto-suspends right after.
--   3. cluster_by + WHERE on the same column
--      Snowflake prunes micropartitions; only the recent ones get scanned.

select
    order_id,
    customer_id,
    cast(order_date as date) as order_date,
    country,
    product_category,
    amount,
    current_timestamp        as dbt_loaded_at
from {{ ref('raw_orders') }}

{% if is_incremental() %}
    where cast(order_date as date) >= (
        select coalesce(max(order_date), '1900-01-01') - interval '3 days'
        from {{ this }}
    )
{% endif %}
