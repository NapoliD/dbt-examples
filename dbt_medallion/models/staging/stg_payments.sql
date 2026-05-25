{{ config(materialized='view') }}

with source as (
    select * from {{ source('raw', 'raw_payments') }}
),

renamed as (
    select
        payment_id,
        order_id,
        cast(amount as decimal(10,2))              as amount,
        method                                     as payment_method,
        cast(paid_at as timestamp)                 as paid_at
    from source
)

select * from renamed
