{{
    config(
        materialized='materialized_view',
        on_configuration_change='apply',
    )
}}

-- ─── PATTERN: materialized view (Snowflake, BigQuery, Postgres) ──────────────
-- WHEN:
--   - Downstream queries hit this constantly (BI tools, APIs)
--   - The transformation is cheap enough that auto-refresh isn't expensive
--   - You want fresh data without dbt orchestration
--
-- HOW IT DIFFERS FROM `table`:
--   - The warehouse auto-refreshes when underlying data changes.
--   - dbt doesn't re-run this on `dbt build` — it just ensures the MV exists
--     with the configured definition.
--
-- WAREHOUSE NOTES:
--   Snowflake — MVs have restrictions (no joins on some accounts). Check tier.
--   BigQuery  — auto-refresh costs slot time; budget for it.
--   Postgres  — manual REFRESH MATERIALIZED VIEW or pg_cron.
--   DuckDB    — falls back to a regular view in this example.

select
    country,
    product_category,
    count(*)         as orders,
    sum(amount)      as gross_revenue,
    avg(amount)      as avg_order_value
from {{ ref('raw_orders') }}
group by country, product_category
