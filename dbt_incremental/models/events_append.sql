{{
    config(
        materialized='incremental',
        incremental_strategy='append',
        unique_key=none,
    )
}}

-- ─── STRATEGY: append ────────────────────────────────────────────────────────
-- Adds new rows. Never deletes, never updates. Cheapest possible.
--
-- USE WHEN:
--   - Source is append-only (event logs, telemetry, audit trails)
--   - You can guarantee no duplicates upstream
--   - You don't need to retract bad data
--
-- DO NOT USE WHEN:
--   - Source can produce duplicates on retry — you'll get dupes here too
--   - You need updates / late-arriving data
--
-- WAREHOUSE SUPPORT: all adapters

select
    event_id,
    user_id,
    event_type,
    cast(event_date as date) as event_date,
    amount
from {{ ref('raw_events') }}

{% if is_incremental() %}
    -- On incremental runs, only ingest events more recent than the latest we have.
    where cast(event_date as date) > (select coalesce(max(event_date), '1900-01-01') from {{ this }})
{% endif %}
