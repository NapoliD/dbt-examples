{{ config(materialized='ephemeral') }}

with orders as (
    select * from {{ ref('stg_orders') }}
),

payments as (
    select
        order_id,
        sum(amount)                   as total_paid,
        count(*)                      as payment_count,
        min(paid_at)                  as first_payment_at,
        max(paid_at)                  as last_payment_at
    from {{ ref('stg_payments') }}
    group by order_id
)

select
    o.order_id,
    o.customer_id,
    o.ordered_at,
    o.order_date,
    o.order_status,
    o.gross_amount,
    o.currency,
    coalesce(p.total_paid, 0)                              as total_paid,
    coalesce(p.payment_count, 0)                           as payment_count,
    p.first_payment_at,
    p.last_payment_at,
    case
        when o.order_status = 'refunded' then 'refunded'
        when p.total_paid is null         then 'unpaid'
        when p.total_paid >= o.gross_amount then 'paid'
        else 'partial'
    end                                                    as payment_state
from orders o
left join payments p on o.order_id = p.order_id
