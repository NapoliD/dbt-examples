{{
    config(
        materialized='incremental',
        incremental_strategy='insert_overwrite',
        partition_by={'field': 'event_date', 'data_type': 'date', 'granularity': 'day'},
    )
}}

-- ─── STRATEGY: insert_overwrite ──────────────────────────────────────────────
-- Replaces ENTIRE PARTITIONS rather than merging row-by-row. The performance
-- weapon of choice at scale — but only if your data is partition-friendly.
--
-- HOW IT WORKS:
--   For each partition (here: event_date) present in this run's SELECT output,
--   the warehouse drops the old partition and writes the new one. Records in
--   partitions not touched by this run are left alone.
--
-- USE WHEN:
--   - Volume is large (10M+ rows/day) and MERGE is your bottleneck
--   - Data is naturally partitioned by date / region / tenant
--   - Backfills replace whole-day chunks, never individual rows
--
-- DO NOT USE WHEN:
--   - Updates happen at random points in history with no partition affinity
--   - No clear partition column exists
--
-- WAREHOUSE SUPPORT:
--   BigQuery ✅ (native)  Databricks ✅ (native)  Snowflake ⚠️ (use `delete+insert`)
--   Redshift ❌  DuckDB ⚠️ (approximated with delete+insert)

select
    event_id,
    user_id,
    event_type,
    cast(event_date as date) as event_date,
    amount
from {{ ref('raw_events') }}

{% if is_incremental() %}
    -- Reprocess the last 3 days fully. Whole partitions get replaced.
    where cast(event_date as date) >= (
        select coalesce(max(event_date), '1900-01-01') - interval '3 days'
        from {{ this }}
    )
{% endif %}
