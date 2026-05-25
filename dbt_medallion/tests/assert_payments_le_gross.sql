-- Singular test: a customer should never have paid more than the gross of an
-- order, unless the order has been refunded (then total_paid may be 0 again).
-- If this returns rows, the build fails.

select
    order_id,
    gross_amount,
    total_paid,
    payment_state
from {{ ref('fct_orders') }}
where total_paid > gross_amount
  and payment_state != 'refunded'
