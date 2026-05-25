{{ config(materialized='table') }}

with orders as (
    select * from {{ ref('fct_orders') }}
    where order_status = 'completed'
)

select
    order_date,
    count(*)                                              as orders,
    count(distinct customer_id)                           as unique_customers,
    sum(gross_amount)::decimal(14,2)                      as gross_revenue,
    sum(total_paid)::decimal(14,2)                        as collected_revenue,
    (sum(gross_amount) - sum(total_paid))::decimal(14,2)  as outstanding_revenue
from orders
group by order_date
order by order_date
