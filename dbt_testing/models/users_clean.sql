{{ config(materialized='view') }}

select
    user_id,
    lower(trim(email))                  as email,
    age,
    plan,
    cast(signup_date as date)           as signup_date,
    upper(country)                      as country_code
from {{ ref('users') }}
