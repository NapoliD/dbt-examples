{{
    config(
        materialized='table',
        contract={'enforced': true}
    )
}}

with customers as (
    select * from {{ ref('stg_customers') }}
),

orders as (
    select
        customer_id,
        count(*)                       as lifetime_orders,
        sum(gross_amount)              as lifetime_gross,
        min(ordered_at)                as first_order_at,
        max(ordered_at)                as last_order_at
    from {{ ref('stg_orders') }}
    where order_status = 'completed'
    group by customer_id
)

select
    c.customer_id,
    c.email,
    c.first_name,
    c.last_name,
    c.country_code,
    c.signup_date,
    coalesce(o.lifetime_orders, 0)                       as lifetime_orders,
    coalesce(o.lifetime_gross, 0)::decimal(12,2)         as lifetime_gross,
    o.first_order_at,
    o.last_order_at,
    case
        when o.lifetime_gross is null      then 'never_purchased'
        when o.lifetime_gross < 100        then 'low_value'
        when o.lifetime_gross < 500        then 'mid_value'
        else 'high_value'
    end                                                  as value_tier
from customers c
left join orders o on c.customer_id = o.customer_id
