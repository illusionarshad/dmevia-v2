-- DMEvia Compliance Suite entitlement shadow tests
-- READ-ONLY fixture query. Safe to run in a development SQL editor.
-- This file does not read customer rows or modify the database.
-- Expected output: every row has passed = true.

with fixtures(
  test_id, environment, plan_name, status, period_end,
  expected_paid_access, expected_rule_radar_level, expected_learning_hub
) as (
  values
    ('ENT-001', 'live', 'Basic',        'active',   now() + interval '7 days', true,  1, true),
    ('ENT-002', 'live', 'Professional', 'active',   now() + interval '7 days', true,  2, true),
    ('ENT-003', 'live', 'Enterprise',   'active',   now() + interval '7 days', true,  3, true),
    ('ENT-004', 'live', 'Basic',        'trialing', now() + interval '7 days', true,  1, true),
    ('ENT-005', 'live', 'Basic',        'active',   now() - interval '1 day',  false, 0, false),
    ('ENT-006', 'live', 'Basic',        'trialing', now() - interval '1 day',  false, 0, false),
    ('ENT-007', 'live', 'Basic',        'active',   null,                      false, 0, false),
    ('ENT-008', 'sandbox', 'Basic',     'active',   now() + interval '7 days', false, 0, false),
    ('ENT-009', 'live', 'Professional', 'past_due', now() + interval '7 days', false, 0, false),
    ('ENT-010', 'live', 'Enterprise',   'paused',   now() + interval '7 days', false, 0, false),
    ('ENT-011', 'live', 'Enterprise',   'canceled', now() + interval '7 days', false, 0, false)
),
evaluated as (
  select *,
    (
      environment = 'live'
      and plan_name in ('Basic', 'Professional', 'Enterprise')
      and status in ('active', 'trialing')
      and period_end is not null
      and period_end > now()
    ) as actual_paid_access,
    case
      when environment <> 'live' or period_end is null or period_end <= now()
        or status not in ('active', 'trialing') then 0
      when plan_name = 'Basic' then 1
      when plan_name = 'Professional' then 2
      when plan_name = 'Enterprise' then 3
      else 0
    end as actual_rule_radar_level
  from fixtures
)
select
  test_id,
  expected_paid_access,
  actual_paid_access,
  expected_rule_radar_level,
  actual_rule_radar_level,
  expected_learning_hub,
  actual_paid_access as actual_learning_hub,
  (
    expected_paid_access = actual_paid_access
    and expected_rule_radar_level = actual_rule_radar_level
    and expected_learning_hub = actual_paid_access
  ) as passed
from evaluated
order by test_id;

-- Additional invariant review queries for a non-production test database:
--
-- 1. Detect more than one non-terminal subscription per user/environment:
-- select user_id, paddle_environment, count(*)
-- from public.subscriptions
-- where subscription_status in ('active','trialing','past_due','paused')
-- group by user_id, paddle_environment
-- having count(*) > 1;
--
-- 2. Detect price/tier mismatches after the private price map is introduced:
-- join public.subscriptions s to private.dmevia_billing_price_map m
--   on m.paddle_environment = s.paddle_environment
--  and m.paddle_price_id = s.paddle_price_id
-- where m.tier_key <> s.plan_name;
--
-- 3. Compare shadow resolver output against current RLS/function decisions.
-- Never run a write or backfill as part of this test file.
