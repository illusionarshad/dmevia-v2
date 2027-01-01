-- DMEvia pre-bill intelligence: versioned CMS source and normalized rule-data foundation.
-- Private schema only. No patient/claim-level data is stored by this feature.

create table if not exists private.dme_rule_sources (
  source_key text primary key,
  issuer text not null,
  dataset_key text not null,
  source_title text not null,
  source_url text not null,
  allowed_host text not null,
  jurisdiction_scope text not null default 'national',
  update_frequency text not null default 'manual_review',
  enabled boolean not null default true,
  last_checked_at timestamptz,
  last_success_at timestamptz,
  last_error text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint dme_rule_sources_scope_check check (jurisdiction_scope in ('national','dme_mac','state','payer'))
);

create table if not exists private.dme_rule_releases (
  id uuid primary key default gen_random_uuid(),
  source_key text not null references private.dme_rule_sources(source_key),
  issuer text not null,
  dataset_key text not null,
  release_version text not null,
  publication_date date,
  effective_from date,
  effective_through date,
  source_document_id text,
  source_file_name text,
  source_url text not null,
  retrieved_at timestamptz not null default now(),
  checksum_sha256 text,
  parser_version text,
  validation_status text not null default 'received',
  validation_notes text,
  supersedes_release_id uuid references private.dme_rule_releases(id),
  raw_storage_path text,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  constraint dme_rule_releases_status_check check (validation_status in ('received','validated','held','rejected','superseded')),
  constraint dme_rule_releases_version_unique unique (source_key, release_version)
);

create index if not exists dme_rule_releases_effective_idx
  on private.dme_rule_releases (dataset_key, effective_from, effective_through)
  where validation_status = 'validated';

create table if not exists private.dme_hcpcs_codes (
  release_id uuid not null references private.dme_rule_releases(id) on delete cascade,
  hcpcs_code text not null,
  short_description text,
  long_description text,
  code_status text not null default 'active',
  effective_from date,
  effective_through date,
  action_code text,
  source_row jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  primary key (release_id, hcpcs_code),
  constraint dme_hcpcs_code_format check (hcpcs_code ~ '^[A-Z0-9]{5}$'),
  constraint dme_hcpcs_status_check check (code_status in ('active','terminated','changed','unknown'))
);

create index if not exists dme_hcpcs_code_lookup_idx
  on private.dme_hcpcs_codes (hcpcs_code, effective_from, effective_through);

create table if not exists private.dme_hcpcs_requirements (
  id uuid primary key default gen_random_uuid(),
  release_id uuid not null references private.dme_rule_releases(id) on delete cascade,
  hcpcs_code text not null,
  requirement_type text not null,
  jurisdiction_scope text not null default 'national',
  jurisdiction_code text,
  effective_from date,
  effective_through date,
  phase_metadata jsonb not null default '{}'::jsonb,
  source_reference text not null,
  source_url text not null,
  source_version text not null,
  requirement_status text not null default 'active',
  created_at timestamptz not null default now(),
  constraint dme_hcpcs_requirements_type_check check (requirement_type in ('prior_authorization','face_to_face','written_order_prior_to_delivery','other')),
  constraint dme_hcpcs_requirements_scope_check check (jurisdiction_scope in ('national','dme_mac','state','payer')),
  constraint dme_hcpcs_requirements_status_check check (requirement_status in ('active','suspended','terminated','unknown'))
);

create index if not exists dme_hcpcs_requirements_lookup_idx
  on private.dme_hcpcs_requirements (hcpcs_code, requirement_type, effective_from, effective_through);

alter table private.dme_rule_sources enable row level security;
alter table private.dme_rule_releases enable row level security;
alter table private.dme_hcpcs_codes enable row level security;
alter table private.dme_hcpcs_requirements enable row level security;

revoke all on private.dme_rule_sources, private.dme_rule_releases, private.dme_hcpcs_codes, private.dme_hcpcs_requirements from public, anon, authenticated;
grant select, insert, update, delete on private.dme_rule_sources, private.dme_rule_releases, private.dme_hcpcs_codes, private.dme_hcpcs_requirements to service_role;

insert into private.dme_rule_sources
(source_key, issuer, dataset_key, source_title, source_url, allowed_host, jurisdiction_scope, update_frequency)
values
('cms_hcpcs_quarterly','CMS','hcpcs_level_ii','HCPCS Quarterly Update','https://www.cms.gov/medicare/coding-billing/healthcare-common-procedure-system/quarterly-update','www.cms.gov','national','quarterly'),
('cms_dmepos_fee_schedule','CMS','dmepos_fee_schedule','DMEPOS Fee Schedule Files','https://www.cms.gov/medicare/payment/fee-schedules/dmepos/dmepos-fee-schedule','www.cms.gov','national','quarterly'),
('cms_dmepos_prior_authorization','CMS','dmepos_prior_authorization','Prior Authorization Process for Certain DMEPOS Items','https://www.cms.gov/data-research/monitoring-programs/medicare-fee-service-compliance-programs/prior-authorization-and-pre-claim-review-initiatives/prior-authorization-process-certain-durable-medical-equipment-prosthetics-orthotics-and-supplies','www.cms.gov','national','event_driven'),
('cms_dmepos_f2f_wopd','CMS','dmepos_f2f_wopd','DMEPOS Order and Face-to-Face Encounter Requirements','https://www.cms.gov/data-research/monitoring-programs/medicare-fee-service-compliance-programs/medical-review-and-education/dmepos-order-requirements','www.cms.gov','national','event_driven'),
('cms_dmepos_master_list','CMS','dmepos_master_list','Master List of DMEPOS Items Potentially Subject to Conditions of Payment','https://www.cms.gov/data-research/monitoring-programs/medicare-fee-service-compliance-programs/medical-review-and-education/master-list-dmepos-items-potentially-subject-conditions-payment','www.cms.gov','national','event_driven')
on conflict (source_key) do update set
  issuer=excluded.issuer, dataset_key=excluded.dataset_key, source_title=excluded.source_title,
  source_url=excluded.source_url, allowed_host=excluded.allowed_host,
  jurisdiction_scope=excluded.jurisdiction_scope, update_frequency=excluded.update_frequency,
  updated_at=now();
