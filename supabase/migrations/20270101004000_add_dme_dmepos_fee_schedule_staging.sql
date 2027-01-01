-- January 2027 CMS DMEPOS fee schedule staging table.
-- Prices are retained as source-provided state/geography and rental/purchase values.
-- A fee amount is not a coverage determination.
create table if not exists private.dme_dmepos_fee_schedule (
  id uuid primary key default gen_random_uuid(),
  release_id uuid not null references private.dme_rule_releases(id) on delete cascade,
  hcpcs_code text not null,
  modifier_1 text,
  modifier_2 text,
  jurisdiction_code text not null,
  category_code text not null,
  ceiling numeric(12,2),
  floor numeric(12,2),
  state_rates jsonb not null default '{}'::jsonb,
  description text,
  source_row jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  constraint dme_fee_code_format check (hcpcs_code ~ '^[A-Z0-9]{5}$'),
  constraint dme_fee_state_rates_object check (jsonb_typeof(state_rates) = 'object')
);
create unique index if not exists dme_dmepos_fee_schedule_row_unique
  on private.dme_dmepos_fee_schedule (release_id, hcpcs_code, coalesce(modifier_1, ''), coalesce(modifier_2, ''), jurisdiction_code, category_code);
create index if not exists dme_dmepos_fee_lookup_idx
  on private.dme_dmepos_fee_schedule (hcpcs_code, jurisdiction_code, category_code);
alter table private.dme_dmepos_fee_schedule enable row level security;
revoke all on private.dme_dmepos_fee_schedule from public, anon, authenticated;
grant select, insert, update, delete on private.dme_dmepos_fee_schedule to service_role;