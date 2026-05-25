{{ config(materialized='view') }}

with source as (
    select * from {{ source('raw', 'raw_customers') }}
),

renamed as (
    select
        customer_id,
        lower(trim(email))                         as email,
        initcap(trim(first_name))                  as first_name,
        initcap(trim(last_name))                   as last_name,
        upper(country)                             as country_code,
        cast(signup_date as date)                  as signup_date
    from source
)

select * from renamed
