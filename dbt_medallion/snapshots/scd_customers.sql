{#
    Type-2 Slowly Changing Dimension over customers.
    Captures historical changes to country_code and email — useful for
    answering "what country was this customer in when they placed order X?"
#}

{% snapshot scd_customers %}

    {{
        config(
            target_schema='snapshots',
            unique_key='customer_id',
            strategy='check',
            check_cols=['email', 'country_code'],
        )
    }}

    select
        customer_id,
        email,
        first_name,
        last_name,
        country_code,
        signup_date
    from {{ ref('stg_customers') }}

{% endsnapshot %}
