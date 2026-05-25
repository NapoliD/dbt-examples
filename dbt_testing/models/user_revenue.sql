{{ config(materialized='table') }}

with purchases as (
    select
        user_id,
        sum(amount)        as total_revenue,
        count(*)           as purchases,
        max(event_ts)      as last_purchase_at
    from {{ ref('events') }}
    where event_type = 'purchase'
    group by user_id
)

select
    u.user_id,
    u.email,
    u.plan,
    coalesce(p.total_revenue, 0)::decimal(12,2)   as total_revenue,
    coalesce(p.purchases, 0)                      as purchases,
    p.last_purchase_at
from {{ ref('users_clean') }} u
left join purchases p on u.user_id = p.user_id
