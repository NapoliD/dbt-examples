{{ config(materialized='view') }}

-- ─── PATTERN: view (zero storage, query-time cost) ───────────────────────────
-- WHEN:
--   - The model is cheap to compute on the fly
--   - Downstream consumers are few and don't query it heavily
--   - You want fresh data without re-running dbt
--
-- COST TRADE-OFF:
--   No storage cost ($0/month for storage), BUT every downstream query pays
--   the compute cost of this view again. If 5 dashboards query this view
--   every 15 minutes, that's 480 query repetitions per day.
--
-- RULE OF THUMB:
--   View if downstream_query_frequency × view_cost < storage_cost + rebuild_cost
--   Table otherwise.

select
    order_id,
    customer_id,
    order_date,
    country,
    upper(country) as country_code,
    case
        when amount < 100  then 'small'
        when amount < 500  then 'medium'
        else 'large'
    end           as size_bucket,
    amount
from {{ ref('raw_orders') }}
