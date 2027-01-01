-- ST is only an exception candidate; require human confirmation of acute-situation criteria.
CREATE OR REPLACE FUNCTION private.evaluate_dme_prebill_pa_phase(p_hcpcs_code text, p_applicability_date date, p_state_code text, p_program_type text, p_claim_type text, p_applicability_date_basis text, p_modifiers text[] DEFAULT ARRAY[]::text[])
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'private'
AS $function$
declare
 v_code text:=upper(trim(coalesce(p_hcpcs_code,'')));
 v_state text:=upper(trim(coalesce(p_state_code,'')));
 v_program text:=lower(trim(coalesce(p_program_type,'')));
 v_claim text:=lower(trim(coalesce(p_claim_type,'')));
 v_basis text:=lower(trim(coalesce(p_applicability_date_basis,'')));
 v_req private.dme_hcpcs_requirements%rowtype;
 v_release private.dme_rule_releases%rowtype;
 v_phase jsonb; v_phase_date date; v_phase_name text; v_states jsonb;
 v_match boolean:=false; v_active_phase jsonb:=null; v_next_phase jsonb:=null;
 v_st_exception boolean:=false; v_mod text;
begin
 if v_code !~ '^[A-Z][0-9]{4}$' or p_applicability_date is null then
  return jsonb_build_object('status','not_evaluated','reason','Valid HCPCS code and applicability date are required.');
 end if;
 if v_program<>'original_medicare_ffs' then
  return jsonb_build_object('status','not_evaluated','reason','CMS FFS PA logic is not applied to this program type; verify the applicable payer/program policy.','program_type',v_program);
 end if;
 if v_claim not in ('purchase','rental') then
  return jsonb_build_object('status','not_evaluated','reason','Claim type must be purchase or rental.');
 end if;
 if (v_claim='rental' and v_basis<>'initial_delivery_date') or (v_claim='purchase' and v_basis<>'date_of_service') then
  return jsonb_build_object('status','not_evaluated','reason','Applicability date basis does not match claim type. Rental series must use initial delivery date; purchase claims must use date of service.','claim_type',v_claim,'applicability_date_basis',v_basis);
 end if;
 select * into v_release from private.dme_rule_releases
 where release_version='CMS-PA-LIST-2026-07-29' and dataset_key='dmepos_prior_authorization' limit 1;
 if v_release.id is null or v_release.validation_status<>'validated' then
  return jsonb_build_object('status','not_evaluated','reason','CMS PA source release is not validated for automated evaluation.','source_version',coalesce(v_release.release_version,'CMS-PA-LIST-2026-07-29'),'source_url',v_release.source_url);
 end if;
 select * into v_req from private.dme_hcpcs_requirements
 where release_id=v_release.id and hcpcs_code=v_code and requirement_type='prior_authorization' limit 1;
 if v_req.id is null then
  return jsonb_build_object('status','not_evaluated','reason','Code is not present in the validated PA dataset; confirm current list/version before concluding no PA applies.','source_version',v_release.release_version,'source_url',v_release.source_url);
 end if;
 if v_req.requirement_status<>'active' then
  return jsonb_build_object('status','not_evaluated','reason','PA requirement row is not approved as active.','requirement_status',v_req.requirement_status,'source_version',v_req.source_version,'source_url',v_req.source_url);
 end if;
 if jsonb_typeof(v_req.phase_metadata->'phases')<>'array' then
  return jsonb_build_object('status','not_evaluated','reason','Normalized PA phase/state data is missing.','source_version',v_req.source_version,'source_url',v_req.source_url);
 end if;
 for v_phase in select value from jsonb_array_elements(v_req.phase_metadata->'phases') loop
  v_phase_date:=(v_phase->>'effective_from')::date;
  v_phase_name:=v_phase->>'phase';
  v_states:=v_phase->'states';
  if v_phase_date is null then
   return jsonb_build_object('status','not_evaluated','reason','A PA phase is missing its effective date.','source_version',v_req.source_version,'source_url',v_req.source_url);
  end if;
  if p_applicability_date<v_phase_date then
   if v_next_phase is null then v_next_phase:=v_phase; end if;
   continue;
  end if;
  if jsonb_typeof(v_states)='string' and lower(v_states#>>'{}')='nationwide' then
   v_match:=true; v_active_phase:=v_phase; exit;
  elsif jsonb_typeof(v_states)='array' then
   if v_state='' then return jsonb_build_object('status','not_evaluated','reason','State is required to evaluate a phased PA program.','source_version',v_req.source_version,'source_url',v_req.source_url,'phase',v_phase_name); end if;
   if v_state !~ '^[A-Z]{2}$' then return jsonb_build_object('status','not_evaluated','reason','A valid two-letter state code is required.','source_version',v_req.source_version,'source_url',v_req.source_url); end if;
   if exists(select 1 from jsonb_array_elements_text(v_states) as s(value) where s.value=v_state) then
    v_match:=true; v_active_phase:=v_phase; exit;
   end if;
  else
   return jsonb_build_object('status','not_evaluated','reason','PA phase state scope is malformed.','source_version',v_req.source_version,'source_url',v_req.source_url);
  end if;
 end loop;
 if not v_match then
  return jsonb_build_object('status','not_required_as_of_date','reason','The code is on the CMS PA list, but no effective phase covers this state on the supplied applicability date.','hcpcs_code',v_code,'applicability_date',p_applicability_date,'applicability_date_basis',v_basis,'state_code',nullif(v_state,''),'next_phase',v_next_phase,'source_version',v_req.source_version,'source_url',v_req.source_url,'phase_source_url',v_req.phase_metadata->>'phase_source_url');
 end if;
 foreach v_mod in array coalesce(p_modifiers,array[]::text[]) loop
  if upper(trim(v_mod))='ST' then v_st_exception:=true; end if;
 end loop;
 if v_st_exception and v_code=any(array['L0456','L0457','L0486','L0631','L0637','L0639','L0648','L0650','L0651','L1832','L1833','L1843','L1844','L1845','L1846','L1851','L1852','L1932','L1951','L3761','L3916']) then
  return jsonb_build_object('status','exception_candidate_review','reason','ST modifier is present for a code with a CMS acute-situation exception. Confirm that the acute-situation criteria are met; if applicable, PA is suspended but 50% prepayment review applies.','hcpcs_code',v_code,'applicability_date',p_applicability_date,'applicability_date_basis',v_basis,'phase',v_active_phase,'prepayment_review_required',true,'manual_review_required',true,'source_version',v_req.source_version,'source_url',v_req.source_url,'phase_source_url',v_req.phase_metadata->>'phase_source_url');
 end if;
 return jsonb_build_object('status','prior_authorization_required','reason','The validated CMS FFS PA phase covers this code, state and applicability date. This does not establish coverage or payment.','hcpcs_code',v_code,'applicability_date',p_applicability_date,'applicability_date_basis',v_basis,'state_code',nullif(v_state,''),'claim_type',v_claim,'phase',v_active_phase,'source_version',v_req.source_version,'source_url',v_req.source_url,'phase_source_url',v_req.phase_metadata->>'phase_source_url','retrieved_at',v_release.retrieved_at);
end;
$function$
;
revoke all on function private.evaluate_dme_prebill_pa_phase(text,date,text,text,text,text,text[]) from public,anon,authenticated;
grant execute on function private.evaluate_dme_prebill_pa_phase(text,date,text,text,text,text,text[]) to service_role;
