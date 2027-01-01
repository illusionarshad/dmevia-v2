-- Stage the current CMS beneficiary-residence-to-DME-MAC mapping.
-- This is intentionally a received/unapproved snapshot. Do not use operationally
-- until independently reconciled and the release is explicitly validated.

insert into private.dme_rule_sources
(source_key,issuer,dataset_key,source_title,source_url,allowed_host,jurisdiction_scope,update_frequency,enabled)
values
('cms_dme_mac_jurisdiction_map','CMS','dme_mac_jurisdiction_map','CMS Medicare Administrative Contractor state jurisdiction directory','https://www.cms.gov/medicare/coverage/determination-process/local','www.cms.gov','national','as_published',true)
on conflict (source_key) do update set source_title=excluded.source_title,source_url=excluded.source_url,allowed_host=excluded.allowed_host,jurisdiction_scope=excluded.jurisdiction_scope,update_frequency=excluded.update_frequency,enabled=true,updated_at=now();

insert into private.dme_rule_releases
(source_key,issuer,dataset_key,release_version,publication_date,effective_from,source_file_name,source_url,retrieved_at,parser_version,validation_status,validation_notes,metadata)
values
('cms_dme_mac_jurisdiction_map','CMS','dme_mac_jurisdiction_map','CMS-DME-MAC-STATE-MAP-2026-12-29',date '2026-12-29',null,'CMS Local Coverage Determinations MAC jurisdiction directory','https://www.cms.gov/medicare/coverage/determination-process/local',now(),'manual-transcription-v1','received','Transcribed from CMS current state-to-MAC table. CMS page last modified 2026-12-29. DME MAC assignment is based on beneficiary permanent residence for DMEPOS claims, not supplier address. Must be independently reconciled and approved before operational use.',jsonb_build_object('page_last_modified','2026-12-29','retrieved_date','2027-01-01','assignment_basis','beneficiary_permanent_residence','excluded_from_fee_locality_fields',true))
on conflict (source_key,release_version) do nothing;

create table if not exists private.dme_dme_mac_jurisdictions (
 id uuid primary key default gen_random_uuid(),
 release_id uuid not null references private.dme_rule_releases(id) on delete restrict,
 state_code text not null check (state_code ~ '^[A-Z]{2}$'),
 state_name text not null,
 dme_mac_jurisdiction text not null check (dme_mac_jurisdiction in ('A','B','C','D')),
 contractor_name text not null,
 assignment_basis text not null default 'beneficiary_permanent_residence' check (assignment_basis='beneficiary_permanent_residence'),
 source_url text not null,
 created_at timestamptz not null default now(),
 unique (release_id,state_code)
);
alter table private.dme_dme_mac_jurisdictions enable row level security;
revoke all on private.dme_dme_mac_jurisdictions from public,anon,authenticated;
grant select,insert,update,delete on private.dme_dme_mac_jurisdictions to service_role;

insert into private.dme_dme_mac_jurisdictions
(release_id,state_code,state_name,dme_mac_jurisdiction,contractor_name,source_url)
select r.id,v.state_code,v.state_name,v.jurisdiction,v.contractor,'https://www.cms.gov/medicare/coverage/determination-process/local'
from private.dme_rule_releases r
cross join (values
('AK','Alaska','D','Noridian Healthcare Solutions'),('AL','Alabama','C','CGS Administrators'),('AR','Arkansas','C','CGS Administrators'),('AZ','Arizona','D','Noridian Healthcare Solutions'),('CA','California','D','Noridian Healthcare Solutions'),('CO','Colorado','C','CGS Administrators'),('CT','Connecticut','A','Noridian Healthcare Solutions'),('DC','District of Columbia','A','Noridian Healthcare Solutions'),('DE','Delaware','A','Noridian Healthcare Solutions'),('FL','Florida','C','CGS Administrators'),('GA','Georgia','C','CGS Administrators'),('HI','Hawaii','D','Noridian Healthcare Solutions'),('IA','Iowa','D','Noridian Healthcare Solutions'),('ID','Idaho','D','Noridian Healthcare Solutions'),('IL','Illinois','B','CGS Administrators'),('IN','Indiana','B','CGS Administrators'),('KS','Kansas','D','Noridian Healthcare Solutions'),('KY','Kentucky','B','CGS Administrators'),('LA','Louisiana','C','CGS Administrators'),('MA','Massachusetts','A','Noridian Healthcare Solutions'),('MD','Maryland','A','Noridian Healthcare Solutions'),('ME','Maine','A','Noridian Healthcare Solutions'),('MI','Michigan','B','CGS Administrators'),('MN','Minnesota','B','CGS Administrators'),('MO','Missouri','D','Noridian Healthcare Solutions'),('MS','Mississippi','C','CGS Administrators'),('MT','Montana','D','Noridian Healthcare Solutions'),('NC','North Carolina','C','CGS Administrators'),('ND','North Dakota','D','Noridian Healthcare Solutions'),('NE','Nebraska','D','Noridian Healthcare Solutions'),('NH','New Hampshire','A','Noridian Healthcare Solutions'),('NJ','New Jersey','A','Noridian Healthcare Solutions'),('NM','New Mexico','C','CGS Administrators'),('NV','Nevada','D','Noridian Healthcare Solutions'),('NY','New York','A','Noridian Healthcare Solutions'),('OH','Ohio','B','CGS Administrators'),('OK','Oklahoma','C','CGS Administrators'),('OR','Oregon','D','Noridian Healthcare Solutions'),('PA','Pennsylvania','A','Noridian Healthcare Solutions'),('PR','Puerto Rico','C','CGS Administrators'),('RI','Rhode Island','A','Noridian Healthcare Solutions'),('SC','South Carolina','C','CGS Administrators'),('SD','South Dakota','D','Noridian Healthcare Solutions'),('TN','Tennessee','C','CGS Administrators'),('TX','Texas','C','CGS Administrators'),('UT','Utah','D','Noridian Healthcare Solutions'),('VA','Virginia','C','CGS Administrators'),('VI','Virgin Islands','C','CGS Administrators'),('VT','Vermont','A','Noridian Healthcare Solutions'),('WA','Washington','D','Noridian Healthcare Solutions'),('WI','Wisconsin','B','CGS Administrators'),('WV','West Virginia','C','CGS Administrators'),('WY','Wyoming','D','Noridian Healthcare Solutions')
) as v(state_code,state_name,jurisdiction,contractor)
where r.source_key='cms_dme_mac_jurisdiction_map' and r.release_version='CMS-DME-MAC-STATE-MAP-2026-12-29'
on conflict (release_id,state_code) do update set state_name=excluded.state_name,dme_mac_jurisdiction=excluded.dme_mac_jurisdiction,contractor_name=excluded.contractor_name,source_url=excluded.source_url;

drop function if exists private.lookup_dme_mac_jurisdiction(text);
create or replace function private.lookup_dme_mac_jurisdiction(p_beneficiary_state_code text,p_claim_context_date date)
returns jsonb language plpgsql security definer set search_path=pg_catalog,private
as $function$
declare
 v_state text:=upper(trim(coalesce(p_beneficiary_state_code,'')));
 v_release private.dme_rule_releases%rowtype;
 v_row private.dme_dme_mac_jurisdictions%rowtype;
 v_snapshot_date date:=date '2026-12-29';
begin
 if coalesce(auth.jwt()->>'role','')<>'service_role' then raise exception 'service_role required'; end if;
 if v_state !~ '^[A-Z]{2}$' or p_claim_context_date is null then
  return jsonb_build_object('status','not_evaluated','reason','A valid beneficiary state/territory code and claim context date are required.');
 end if;
 if p_claim_context_date<v_snapshot_date then
  return jsonb_build_object('status','not_evaluated','reason','This CMS jurisdiction snapshot does not establish historical state assignment before its snapshot date.','snapshot_date',v_snapshot_date);
 end if;
 select * into v_release from private.dme_rule_releases
 where source_key='cms_dme_mac_jurisdiction_map' and release_version='CMS-DME-MAC-STATE-MAP-2026-12-29'
 order by retrieved_at desc limit 1;
 if v_release.id is null or v_release.validation_status<>'validated' then
  return jsonb_build_object('status','not_evaluated','reason','CMS DME MAC jurisdiction map is not validated for automated use.','source_version',coalesce(v_release.release_version,'CMS-DME-MAC-STATE-MAP-2026-12-29'),'source_url',v_release.source_url,'snapshot_date',v_snapshot_date);
 end if;
 select * into v_row from private.dme_dme_mac_jurisdictions where release_id=v_release.id and state_code=v_state;
 if v_row.id is null then
  return jsonb_build_object('status','not_evaluated','reason','No state mapping exists in the validated CMS snapshot.','state_code',v_state,'source_version',v_release.release_version,'source_url',v_release.source_url);
 end if;
 return jsonb_build_object('status','mapped_snapshot','state_code',v_row.state_code,'state_name',v_row.state_name,'dme_mac_jurisdiction',v_row.dme_mac_jurisdiction,'contractor_name',v_row.contractor_name,'assignment_basis',v_row.assignment_basis,'claim_context_date',p_claim_context_date,'snapshot_date',v_snapshot_date,'source_version',v_release.release_version,'source_url',v_row.source_url,'retrieved_at',v_release.retrieved_at,'historical_applicability_established',false);
end;
$function$;
revoke all on function private.lookup_dme_mac_jurisdiction(text,date) from public,anon,authenticated;
grant execute on function private.lookup_dme_mac_jurisdiction(text,date) to service_role;
