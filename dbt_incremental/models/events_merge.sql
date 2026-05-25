{{
    config(
        materialized='incremental',
        incremental_strategy='merge',
        unique_key='event_id',
        merge_update_columns=['event_type', 'amount', 'event_date'],
    )
}}

-- ─── STRATEGY: merge ─────────────────────────────────────────────────────────
-- UPSERT semantics. Matches on unique_key; updates if present, inserts if not.
-- Default on Snowflake, BigQuery, Databricks. The "safe" default.
--
-- USE WHEN:
--   - Source can re-emit records (CDC streams, ELT tools, retried jobs)
--   - You need late-arriving updates to overwrite earlier values
--   - You have a real unique_key — single-column or surrogate via dbt_utils.generate_surrogate_key
--
-- DO NOT USE WHEN:
--   - Volume is so high that MERGE becomes the bottleneck (then: insert_overwrite + partitions)
--   - On Redshift — MERGE was added in late 2023 and has caveats (test thoroughly)
--
-- WAREHOUSE SUPPORT:
--   Snowflake ✅  BigQuery ✅  Databricks ✅  DuckDB ✅  Redshift ⚠️ (recent, has caveats)

select
    event_id,
    user_id,
    event_type,
    cast(event_date as date) as event_date,
    amount
from {{ ref('raw_events') }}

{% if is_incremental() %}
    -- Only process records newer than the most recent we have, plus a small
    -- lookback window to catch late-arriving updates.
    where cast(event_date as date) >= (
        select coalesce(max(event_date), '1900-01-01') - interval '3 days'
        from {{ this }}
    )
{% endif %}
