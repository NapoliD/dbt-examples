{{
    config(
        materialized='table',
        snowflake_warehouse='TRANSFORMING_XS',
        cluster_by=['order_date', 'country'],
        partition_by={'field': 'order_date', 'data_type': 'date'},
    )
}}

-- ─── PATTERN: full-refresh table with clustering + partitioning ──────────────
-- WHEN: small/mid-sized facts that are queried by date + a low-cardinality
--       dimension (country, tenant, region).
--
-- CONFIG NOTES (these are warehouse-specific, dbt ignores ones that don't apply):
--   snowflake_warehouse  : run THIS model on a small warehouse — save XL for joins
--   cluster_by           : Snowflake / BigQuery — physical co-location for filters
--   partition_by         : BigQuery — actual partitions; pruning is automatic

select
    order_id,
    customer_id,
    cast(order_date as date) as order_date,
    country,
    product_category,
    amount
from {{ ref('raw_orders') }}
