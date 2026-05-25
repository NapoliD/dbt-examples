{{ config(materialized='table') }}

select
    order_id,
    customer_id,
    ordered_at,
    order_date,
    order_status,
    gross_amount,
    total_paid,
    payment_count,
    payment_state,
    currency
from {{ ref('int_orders_with_payments') }}
