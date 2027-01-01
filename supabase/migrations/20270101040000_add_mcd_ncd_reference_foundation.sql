-- CMS MCD Article/NCD reference foundations. Deliberately exclude ARTICLE.description and
-- all article coding crosswalks from the commercial DMEvia policy corpus pending license review.
insert into private.dme_rule_sources(source_key,issuer,dataset_key,source_title,source_url,allowed_host,jurisdiction_scope,update_frequency,enabled)
values
('cms_mcd_current_ncd','CMS','mcd_ncd','CMS Medicare Coverage Database current NCD export','https://downloads.cms.gov/medicare-coverage-database/downloads/exports/ncd.zip','downloads.cms.gov','national','weekly_thursday',true)
on conflict(source_key) do update set source_url=excluded.source_url,enabled=true,updated_at=now();

insert into private.dme_rule_releases
(source_key,issuer,dataset_key,release_version,publication_date,source_url,retrieved_at,validation_status,metadata)
select 'cms_mcd_current_ncd','CMS','mcd_ncd','CMS-MCD-NCD-2026-12-27',date '2026-12-31',
'https://downloads.cms.gov/medicare-coverage-database/downloads/exports/ncd.zip',now(),'received',
'{"data_as_of":"2026-12-27","released":"2026-12-31","snapshot_type":"current_latest_document_version","update_frequency":"weekly_thursday","coverage_text_requires_separate_validation":true}'::jsonb
where not exists(select 1 from private.dme_rule_releases where release_version='CMS-MCD-NCD-2026-12-27');

create table if not exists private.dme_mcd_ncd_documents (
 id uuid primary key default gen_random_uuid(),
 release_id uuid not null references private.dme_rule_releases(id),
 ncd_id text not null,
 ncd_version integer not null,
 national_coverage_type boolean not null,
 coverage_level_code text not null,
 manual_section text not null,
 manual_section_title text not null,
 effective_date date not null,
 implementation_date date,
 termination_date date,
 item_service_description text,
 indications_limitations text,
 cross_reference_text text,
 other_text text,
 transmittal_number text,
 transmittal_issue_date date,
 transmittal_url text,
 change_request_number text,
 publication_code text not null,
 revision_history_text text,
 under_review boolean not null,
 lab_ncd boolean not null,
 keyword text,
 created_timestamp timestamptz not null,
 last_updated_timestamp timestamptz not null,
 last_cleared_timestamp timestamptz not null,
 ama_cpt_notice boolean not null,
 source_url text not null,
 source_file_sha256 text not null,
 created_at timestamptz not null default now(),
 unique(release_id,ncd_id,ncd_version),
 check(coverage_level_code in ('1','2','3')),
 check(source_url like 'https://%cms.gov/%' or source_url like 'https://downloads.cms.gov/%')
);
create table if not exists private.dme_mcd_ncd_benefit_categories (
 id uuid primary key default gen_random_uuid(),
 ncd_document_id uuid not null references private.dme_mcd_ncd_documents(id) on delete cascade,
 benefit_category_code text not null,
 created_timestamp timestamptz not null,
 last_updated_timestamp timestamptz not null,
 unique(ncd_document_id,benefit_category_code)
);
alter table private.dme_mcd_ncd_documents enable row level security;
alter table private.dme_mcd_ncd_benefit_categories enable row level security;
revoke all on private.dme_mcd_ncd_documents,private.dme_mcd_ncd_benefit_categories from public,anon,authenticated;
grant select,insert,update,delete on private.dme_mcd_ncd_documents,private.dme_mcd_ncd_benefit_categories to service_role;
create index if not exists dme_mcd_ncd_dates_idx on private.dme_mcd_ncd_documents(effective_date,implementation_date,termination_date);
create index if not exists dme_mcd_ncd_manual_idx on private.dme_mcd_ncd_documents(manual_section);
