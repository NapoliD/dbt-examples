{{ config(severity='warn') }}

-- Singular test, configured as `warn`: shouldn't fail the build, just notify.
-- Catches the same email appearing on multiple user_ids — possible duplicate signup.

select
    email,
    count(*) as occurrences
from {{ ref('users_clean') }}
group by email
having count(*) > 1
