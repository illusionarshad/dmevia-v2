-- CMS MCD DME LCD reference model.
-- Deliberately stores only DME MAC LCD metadata and HCPCS Level II identifiers.
-- Never store CPT codes/descriptions, CPT-derived text, or unrestricted article bodies.
-- No coverage conclusions are made from code/document association alone.

create table if not exists private.dme_mcd_lcd_documents (
 id uuid primary key default gen_random_uuid(),
 release_id uuid not null references private.dme_rule_releases(id) on delete restrict,
 lcd_id text not null,
 lcd_version integer not null,
 title text not null,
 display_id text,
 status text not null check (status in ('A','R','P')),
 original_effective_date date,
 determination_end_date date,
 revision_effective_date date,
 revision_end_date date,
 date_retired date,
 contractor_ids jsonb not null default '[]'::jsonb,
 contractor_numbers jsonb not null default '[]'::jsonb,
 dme_mac_jurisdictions text[] not null default '{}',
 source_url text not null,
 source_file_sha256 text not null,
 created_at timestamptz not null default now(),
 unique(release_id,lcd_id,lcd_version)
);
create table if not exists private.dme_mcd_lcd_hcpcs (
 id uuid primary key default gen_random_uuid(),
 lcd_document_id uuid not null references private.dme_mcd_lcd_documents(id) on delete cascade,
 hcpcs_code text not null check (hcpcs_code ~ '^[A-Z][0-9]{4}$'),
 code_effective_date date,
 code_end_date date,
 source_url text not null,
 created_at timestamptz not null default now(),
 unique(lcd_document_id,hcpcs_code,code_effective_date,code_end_date)
);
alter table private.dme_mcd_lcd_documents enable row level security;
alter table private.dme_mcd_lcd_hcpcs enable row level security;
revoke all on private.dme_mcd_lcd_documents,private.dme_mcd_lcd_hcpcs from public,anon,authenticated;
grant select,insert,update,delete on private.dme_mcd_lcd_documents,private.dme_mcd_lcd_hcpcs to service_role;
create index if not exists dme_mcd_lcd_docs_release_status_idx on private.dme_mcd_lcd_documents(release_id,status);
create index if not exists dme_mcd_lcd_hcpcs_code_idx on private.dme_mcd_lcd_hcpcs(hcpcs_code);
create index if not exists dme_mcd_lcd_docs_jurisdiction_idx on private.dme_mcd_lcd_documents using gin(dme_mac_jurisdictions);

create or replace function private.lookup_dme_mcd_lcd_references(
 p_hcpcs_code text,
 p_beneficiary_state text,
 p_date_of_service date
) returns jsonb
language plpgsql security definer set search_path=pg_catalog,private
as $function$
declare
 v_code text:=upper(trim(coalesce(p_hcpcs_code,'')));
 v_state text:=upper(trim(coalesce(p_beneficiary_state,'')));
 v_release private.dme_rule_releases%rowtype;
 v_mac jsonb;
 v_jurisdiction text;
 v_results jsonb;
begin
 if coalesce(auth.jwt()->>'role','')<>'service_role' then raise exception 'service_role required'; end if;
 if v_code !~ '^[A-Z][0-9]{4}$' or v_state !~ '^[A-Z]{2}$' or p_date_of_service is null then
  return jsonb_build_object('status','not_evaluated','reason','A valid HCPCS Level II code, beneficiary state and date of service are required.');
 end if;
 select * into v_release from private.dme_rule_releases
 where source_key='cms_mcd_current_lcd' and release_version='CMS-MCD-LCD-2026-12-27'
 order by retrieved_at desc limit 1;
 if v_release.id is null or v_release.validation_status<>'validated' then
  return jsonb_build_object('status','not_evaluated','reason','CMS MCD LCD dataset is not validated for automated references.','source_version',coalesce(v_release.release_version,'CMS-MCD-LCD-2026-12-27'),'source_url',v_release.source_url);
 end if;
 v_mac:=private.lookup_dme_mac_jurisdiction(v_state,p_date_of_service);
 if coalesce(v_mac->>'status','')<>'mapped_snapshot' then
  return jsonb_build_object('status','not_evaluated','reason','Beneficiary state-to-DME-MAC mapping is not approved or applicable.','jurisdiction_result',v_mac);
 end if;
 v_jurisdiction:=v_mac->>'dme_mac_jurisdiction';
 select jsonb_agg(jsonb_build_object(
   'lcd_id',d.lcd_id,'lcd_version',d.lcd_version,'title',d.title,'status',d.status,
   'revision_effective_date',d.revision_effective_date,'revision_end_date',d.revision_end_date,
   'source_url',d.source_url,'source_file_sha256',d.source_file_sha256,
   'jurisdiction',v_jurisdiction
 ) order by d.lcd_id,d.lcd_version)
 into v_results
 from private.dme_mcd_lcd_hcpcs h
 join private.dme_mcd_lcd_documents d on d.id=h.lcd_document_id
 where d.release_id=v_release.id
 and d.status='A' and d.display_id is null
 and v_jurisdiction=any(d.dme_mac_jurisdictions)
 and h.hcpcs_code=v_code
 and (h.code_effective_date is null or h.code_effective_date<=p_date_of_service)
 and (h.code_end_date is null or h.code_end_date>=p_date_of_service)
 and (d.revision_effective_date is null or d.revision_effective_date<=p_date_of_service)
 and (d.revision_end_date is null or d.revision_end_date>=p_date_of_service)
 and (d.original_effective_date is null or d.original_effective_date<=p_date_of_service)
 and (d.determination_end_date is null or d.determination_end_date>=p_date_of_service);
 return jsonb_build_object(
  'status',case when v_results is null then 'no_document_reference_found' else 'document_references_found' end,
  'coverage_determination','not_provided',
  'reason',case when v_results is null then 'No matching active DME MAC LCD code reference was found in the validated CMS snapshot. This does not establish noncoverage.' else 'Matching DME MAC LCD reference(s) found. Review the official LCD and all applicable criteria; code association alone is not a coverage determination.' end,
  'hcpcs_code',v_code,'beneficiary_state',v_state,'date_of_service',p_date_of_service,
  'dme_mac_jurisdiction',v_jurisdiction,'source_version',v_release.release_version,
  'source_url',v_release.source_url,'documents',coalesce(v_results,'[]'::jsonb)
 );
end;
$function$;
revoke all on function private.lookup_dme_mcd_lcd_references(text,text,date) from public,anon,authenticated;
grant execute on function private.lookup_dme_mcd_lcd_references(text,text,date) to service_role;
