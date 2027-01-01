-- Separate CMS Parenteral and Enteral Nutrition fee schedule dataset.
create table if not exists private.dme_pen_fee_schedule (
 id uuid primary key default gen_random_uuid(),
 release_id uuid not null references private.dme_rule_releases(id) on delete restrict,
 hcpcs_code text not null,
 modifier_1 text,
 modifier_2 text,
 state_rates jsonb not null,
 description text not null,
 source_row jsonb not null default '{}'::jsonb,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),
 constraint dme_pen_fee_schedule_code_valid check(hcpcs_code ~ '^[A-Z][0-9]{4}$'),
 constraint dme_pen_fee_schedule_state_rates_object check(jsonb_typeof(state_rates)='object')
);
create unique index if not exists dme_pen_fee_schedule_release_code_modifiers_uidx on private.dme_pen_fee_schedule(release_id,hcpcs_code,(coalesce(modifier_1,'')),(coalesce(modifier_2,'')));
create index if not exists dme_pen_fee_schedule_code_idx on private.dme_pen_fee_schedule(hcpcs_code);
alter table private.dme_pen_fee_schedule enable row level security;
revoke all on private.dme_pen_fee_schedule from public,anon,authenticated;
grant select,insert,update,delete on private.dme_pen_fee_schedule to service_role;
insert into private.dme_rule_releases(source_key,issuer,dataset_key,release_version,publication_date,effective_from,source_document_id,source_file_name,source_url,retrieved_at,checksum_sha256,parser_version,validation_status,validation_notes,metadata)
select 'cms_dmepos_fee_schedule','CMS','dmepos_pen_fee_schedule','CMS-DMEPOS-PEN-2027-01',date '2026-11-24',date '2027-01-01','dme27.zip','DMEPEN27_JAN.txt','https://www.cms.gov/files/zip/dme27.zip',now(),'8ee53451f4021fa131df09c504d71b97a5b3eff8b95735779adad8e5dd1a0a5c','dmevia-cms-pen-import-v1','received','Separate PEN file within the January 2027 CMS DMEPOS archive; 50 combinations and 2,650 state records expected.',jsonb_build_object('archive_sha256','8ee53451f4021fa131df09c504d71b97a5b3eff8b95735779adad8e5dd1a0a5c','archive_member','DMEPEN27_JAN.txt','expected_combinations',50,'expected_state_records',2650,'distinct_hcpcs_codes',36,'row_data_loaded',false)
where not exists(select 1 from private.dme_rule_releases where release_version='CMS-DMEPOS-PEN-2027-01');
CREATE OR REPLACE FUNCTION public.dmevia_import_pen_fee_batch(p_release_version text, p_rows jsonb)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'private'
AS $function$
declare v_release_id uuid; v_count integer;
begin
 if coalesce(auth.jwt()->>'role','')<>'service_role' then raise exception 'service_role required'; end if;
 if jsonb_typeof(p_rows)<>'array' or jsonb_array_length(p_rows)>100 then raise exception 'Expected JSON array of at most 100 PEN fee rows'; end if;
 select id into v_release_id from private.dme_rule_releases where release_version=p_release_version and source_key='cms_dmepos_fee_schedule' and dataset_key='dmepos_pen_fee_schedule' and validation_status='received' for update;
 if v_release_id is null then raise exception 'PEN release not found or not in received state'; end if;
 insert into private.dme_pen_fee_schedule(release_id,hcpcs_code,modifier_1,modifier_2,state_rates,description,source_row)
 select v_release_id,upper(trim(x.hcpcs_code)),nullif(upper(trim(x.modifier_1)),''),nullif(upper(trim(x.modifier_2)),''),x.state_rates,trim(x.description),coalesce(x.source_row,'{}'::jsonb)
 from jsonb_to_recordset(p_rows) as x(hcpcs_code text,modifier_1 text,modifier_2 text,state_rates jsonb,description text,source_row jsonb)
 where upper(trim(x.hcpcs_code)) ~ '^[A-Z][0-9]{4}$'
 and jsonb_typeof(x.state_rates)='object'
 and (select count(*) from jsonb_object_keys(x.state_rates))=53
 and nullif(trim(x.description),'') is not null
 on conflict(release_id,hcpcs_code,(coalesce(modifier_1,'')),(coalesce(modifier_2,'')))
 do update set state_rates=excluded.state_rates,description=excluded.description,source_row=excluded.source_row,updated_at=now();
 get diagnostics v_count=row_count; return v_count;
end; $function$
;

revoke all on function public.dmevia_import_pen_fee_batch(text,jsonb) from public,anon,authenticated;
grant execute on function public.dmevia_import_pen_fee_batch(text,jsonb) to service_role;
