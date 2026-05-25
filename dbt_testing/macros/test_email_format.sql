{#
    Custom generic test: validates that a column contains valid-looking email
    addresses. Returns rows that DO NOT match — failing rows.

    Usage in a yaml file:
        columns:
          - name: email
            data_tests:
              - email_format
#}

{% test email_format(model, column_name) %}

    select {{ column_name }}
    from {{ model }}
    where {{ column_name }} is not null
      and not regexp_matches({{ column_name }}, '^[^@\s]+@[^@\s]+\.[^@\s]+$')

{% endtest %}
