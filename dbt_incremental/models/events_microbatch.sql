{{
    config(
        materialized='incremental',
        incremental_strategy='microbatch',
        event_time='event_ts',
        begin='2024-01-01',
        batch_size='day',
        lookback=2,
    )
}}

-- ─── STRATEGY: microbatch (dbt 1.9+) ─────────────────────────────────────────
-- The new (and finally good) way to handle time-partitioned incrementals.
-- dbt itself loops over batches, you write ONE select. No more is_incremental()
-- ceremony in user code.
--
-- HOW IT WORKS:
--   - You declare event_time, begin, batch_size, lookback.
--   - dbt computes which batches need to run (per execution, or for backfills).
--   - For each batch, dbt automatically filters your model to that batch's window
--     and replaces the corresponding partition in the destination table.
--
-- USE WHEN:
--   - Time-series data with a clear event_time column
--   - You want backfills to be a one-liner: `dbt run --event-time-start 2024-06-01 --event-time-end 2024-06-10`
--   - You're on dbt 1.9+
--
-- WAREHOUSE SUPPORT (as of dbt 1.9):
--   Snowflake ✅  BigQuery ✅  Databricks ✅  Postgres ✅  Redshift ⚠️ (limited)
--
-- NOTE: this file uses event_ts (timestamp) — derived inline from event_date
-- for demo purposes.

select
    event_id,
    user_id,
    event_type,
    cast(event_date as timestamp) as event_ts,
    cast(event_date as date)      as event_date,
    amount
from {{ ref('raw_events') }}

-- ⚠️  Notice: no is_incremental() guard. dbt handles batch filtering for us.
