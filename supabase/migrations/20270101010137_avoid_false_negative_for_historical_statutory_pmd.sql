-- Prevent a false negative for historical statutory PMD requirements.
-- The staged list's initial 2022 publication date must not be treated as the
-- start of the pre-existing statutory PMD requirement.
create or replace function private.evaluate_dme_f2f_wopd_list_membership(p_hcpcs_code text,p_applicability_date date)
returns jsonb language plpgsql security definer set search_path=pg_catalog,private as $$
declare
 v_code text:=upper(trim(coalesce(p_hcpcs_code,'')));
 v_release private.dme_rule_releases%rowtype;
 v_req private.dme_hcpcs_requirements%rowtype;
 v_period private.dme_hcpcs_requirement_periods%rowtype;
 v_next private.dme_hcpcs_requirement_periods%rowtype;
begin
 if v_code !~ '^[A-Z][0-9]{4}$' or p_applicability_date is null then
  return jsonb_build_object('status','not_evaluated','reason','Valid HCPCS code and applicability date are required.');
 end if;
 select * into v_release from private.dme_rule_releases where release_version='CMS-F2F-WOPD-LIST-2026-10-28' and dataset_key='dmepos_f2f_wopd' limit 1;
 if v_release.id is null or v_release.validation_status<>'validated' then
  return jsonb_build_object('status','not_evaluated','reason','CMS F2F/WOPD source release is not validated for automated evaluation.','source_version',coalesce(v_release.release_version,'CMS-F2F-WOPD-LIST-2026-10-28'),'source_url',v_release.source_url);
 end if;
 select * into v_req from private.dme_hcpcs_requirements where release_id=v_release.id and hcpcs_code=v_code and requirement_type='face_to_face' limit 1;
 if v_req.id is null then
  return jsonb_build_object('status','not_evaluated','reason','Code is not present in the validated F2F/WOPD dataset; confirm the current list/version before concluding no requirement applies.','source_version',v_release.release_version,'source_url',v_release.source_url);
 end if;
 if v_req.requirement_status<>'active' then
  return jsonb_build_object('status','not_evaluated','reason','F2F/WOPD requirement row is not approved as active.','requirement_status',v_req.requirement_status,'source_version',v_req.source_version,'source_url',v_req.source_url);
 end if;
 select * into v_period from private.dme_hcpcs_requirement_periods where requirement_id=v_req.id and effective_from<=p_applicability_date and (effective_through is null or effective_through>=p_applicability_date) order by effective_from desc limit 1;
 if v_period.id is not null then
  return jsonb_build_object('status','f2f_wopd_listed','reason','The validated CMS F2F/WOPD list includes this code on the supplied applicability date. This membership check does not determine whether the encounter or order documentation is complete.','hcpcs_code',v_code,'applicability_date',p_applicability_date,'statutory_pmd_requirement',v_period.statutory,'effective_from',v_period.effective_from,'effective_through',v_period.effective_through,'source_reference',v_period.source_reference,'source_version',v_period.source_version,'source_url',v_period.source_url,'retrieved_at',v_release.retrieved_at);
 end if;
 if coalesce((v_req.phase_metadata->>'statutory_pmd_requirement')::boolean,false) and p_applicability_date<date '2022-04-13' then
  return jsonb_build_object('status','not_evaluated','reason','This is a statutory PMD item. The staged list period begins 2022-04-13, but statutory PMD requirements predate this list; a separate historical PMD rule check is required.','hcpcs_code',v_code,'applicability_date',p_applicability_date,'statutory_pmd_requirement',true,'source_version',v_release.release_version,'source_url',v_release.source_url);
 end if;
 select * into v_next from private.dme_hcpcs_requirement_periods where requirement_id=v_req.id and effective_from>p_applicability_date order by effective_from limit 1;
 return jsonb_build_object('status','not_listed_as_of_date','reason','The code has a known CMS F2F/WOPD list history but no active list period covers the supplied date.','hcpcs_code',v_code,'applicability_date',p_applicability_date,'next_period',case when v_next.id is null then null else jsonb_build_object('effective_from',v_next.effective_from,'source_reference',v_next.source_reference) end,'source_version',v_release.release_version,'source_url',v_release.source_url);
end; $$;
revoke all on function private.evaluate_dme_f2f_wopd_list_membership(text,date) from public,anon,authenticated;
grant execute on function private.evaluate_dme_f2f_wopd_list_membership(text,date) to service_role;
