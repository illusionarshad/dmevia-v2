-- CMS Article metadata only. The ARTICLE.description field and all coding tables are excluded
-- because CMS documents can contain CPT/ICD material subject to third-party licensing.
create table if not exists private.dme_mcd_article_documents (
 id uuid primary key default gen_random_uuid(),
 release_id uuid not null references private.dme_rule_releases(id),
 article_id text not null,
 article_version integer not null,
 article_type text not null,
 title text not null,
 publication_date date,
 effective_date date,
 end_date date,
 status text not null,
 last_updated_date date not null,
 key_article boolean,
 article_revision_end_date date,
 date_retired date,
 icd10_document boolean not null,
 cms_coverage_policy_reference text,
 display_id text,
 source_url text not null,
 source_file_sha256 text not null,
 created_at timestamptz not null default now(),
 unique(release_id,article_id,article_version),
 check(status in ('A','R')),
 check(display_id is null),
 check(source_url like 'https://%cms.gov/%' or source_url like 'https://downloads.cms.gov/%')
);
alter table private.dme_mcd_article_documents enable row level security;
revoke all on private.dme_mcd_article_documents from public,anon,authenticated;
grant select,insert,update,delete on private.dme_mcd_article_documents to service_role;
create index if not exists dme_mcd_article_dates_idx on private.dme_mcd_article_documents(effective_date,end_date,date_retired);
create index if not exists dme_mcd_article_title_idx on private.dme_mcd_article_documents using gin(to_tsvector('english',title));
