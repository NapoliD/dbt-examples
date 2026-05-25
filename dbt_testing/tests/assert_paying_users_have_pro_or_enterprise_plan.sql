-- Tier 4: Singular test.
-- Business invariant: anyone with revenue > 0 should not be on the 'free' plan.
-- If this returns rows, the build fails.

select
    u.user_id,
    u.email,
    u.plan,
    r.total_revenue
from {{ ref('users_clean') }} u
join {{ ref('user_revenue') }} r using (user_id)
where r.total_revenue > 0
  and u.plan = 'free'
