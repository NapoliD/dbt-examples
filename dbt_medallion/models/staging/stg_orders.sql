{{ config(materialized='view') }}

with source as (
    select * from {{ source('raw', 'raw_orders') }}
),

renamed as (
    select
        order_id,
        customer_id,
        cast(order_ts as timestamp)                as ordered_at,
        cast(order_ts as date)                     as order_date,
        status                                     as order_status,
        cast(gross_amount as decimal(10,2))        as gross_amount,
        currency
    from source
    where status != 'cancelled'
)

select * from renamed
