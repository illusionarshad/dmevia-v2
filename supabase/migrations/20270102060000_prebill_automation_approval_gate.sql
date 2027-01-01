alter table private.dme_rule_releases
  add column if not exists automation_approval_status text not null default 'blocked',
  add column if not exists automation_approval_scope text,
  add column if not exists automation_approved_at timestamptz,
  add column if not exists automation_approved_by uuid references auth.users(id),
  add column if not exists automation_approval_notes text;
do $block$
begin
  if not exists (select 1 from pg_constraint where conrelid='private.dme_rule_releases'::regclass and conname='dme_rule_releases_automation_approval_status_check') then
    alter table private.dme_rule_releases add constraint dme_rule_releases_automation_approval_status_check
      check (automation_approval_status in ('blocked','approved','suspended'));
  end if;
end
$block$;
comment on column private.dme_rule_releases.validation_status is 'Structural/source-ingestion validation only. This is not approval for customer-facing automated evaluation.';
comment on column private.dme_rule_releases.automation_approval_status is 'Separate fail-closed business/legal approval gate for automated evaluation. Defaults to blocked.';
CREATE OR REPLACE FUNCTION private.evaluate_dme_f2f_wopd_list_membership(p_hcpcs_code text, p_applicability_date date)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'private'
AS $function$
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
 if v_release.id is null or v_release.validation_status<>'validated' or v_release.automation_approval_status<>'approved' then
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
end; $function$;

CREATE OR REPLACE FUNCTION private.evaluate_dme_prebill_code(p_hcpcs_code text, p_date_of_service date, p_state_code text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'private'
AS $function$
declare
 v_code private.dme_hcpcs_codes%rowtype;
 v_release private.dme_rule_releases%rowtype;
 v_result jsonb:=jsonb_build_object(
  'overall_status','not_evaluated',
  'reason','No validated CMS HCPCS release is available.',
  'hcpcs_code',upper(trim(coalesce(p_hcpcs_code,''))),
  'date_of_service',p_date_of_service,
  'checks',jsonb_build_array(),
  'disclaimer','This is a limited pre-bill reference check, not a coverage or payment determination.'
 );
begin
 if p_hcpcs_code is null or upper(trim(p_hcpcs_code)) !~ '^[A-Z][0-9]{4}$' or p_date_of_service is null then
  return jsonb_set(v_result,'{reason}',to_jsonb('A valid HCPCS Level II code and date of service are required.'::text));
 end if;
 select * into v_release from private.dme_rule_releases
 where dataset_key='hcpcs_level_ii' and validation_status='validated'
 and (effective_from is null or effective_from<=p_date_of_service)
 and (effective_through is null or effective_through>=p_date_of_service)
 order by effective_from desc nulls last,retrieved_at desc limit 1;
 if v_release.id is null or v_release.validation_status<>'validated' or v_release.automation_approval_status<>'approved' then return v_result; end if;
 select * into v_code from private.dme_hcpcs_codes
 where release_id=v_release.id and hcpcs_code=upper(trim(p_hcpcs_code))
 and (effective_from is null or effective_from<=p_date_of_service)
 and (effective_through is null or effective_through>=p_date_of_service) limit 1;
 if v_code.hcpcs_code is null then
  v_result:=jsonb_set(v_result,'{reason}',to_jsonb('Code not found in the validated CMS release; confirm code set/version before billing.'::text));
  v_result:=jsonb_set(v_result,'{checks}',jsonb_build_array(jsonb_build_object('check','hcpcs_validity','status','action_required','source_version',v_release.release_version,'source_url',v_release.source_url)));
  v_result:=jsonb_set(v_result,'{overall_status}',to_jsonb('action_required'::text));
  return v_result;
 end if;
 return jsonb_build_object(
  'overall_status','not_evaluated',
  'reason','HCPCS code status is checked independently. Review the separate PA, F2F/WOPD and LCD results for their own date and payer context.',
  'hcpcs_code',v_code.hcpcs_code,
  'description',coalesce(v_code.long_description,v_code.short_description),
  'date_of_service',p_date_of_service,
  'checks',jsonb_build_array(jsonb_build_object(
   'check','hcpcs_validity',
   'status',case when v_code.code_status='active' then 'pass_limited' else 'action_required' end,
   'code_status',v_code.code_status,
   'source_version',v_release.release_version,
   'effective_from',v_code.effective_from,
   'effective_through',v_code.effective_through,
   'source_url',v_release.source_url,
   'retrieved_at',v_release.retrieved_at
  )),
  'disclaimer','A code-status pass does not establish coverage, medical necessity, authorization, correct modifiers, units, or payment.'
 );
end;
$function$;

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
 if v_release.id is null or v_release.validation_status<>'validated' or v_release.automation_approval_status<>'approved' then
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
   v_match:=true; v_active_phase:=v_phase;
  elsif jsonb_typeof(v_states)='array' then
   if v_state='' then return jsonb_build_object('status','not_evaluated','reason','State is required to evaluate a phased PA program.','source_version',v_req.source_version,'source_url',v_req.source_url,'phase',v_phase_name); end if;
   if v_state !~ '^[A-Z]{2}$' then return jsonb_build_object('status','not_evaluated','reason','A valid two-letter state code is required.','source_version',v_req.source_version,'source_url',v_req.source_url); end if;
   if exists(select 1 from jsonb_array_elements_text(v_states) as s(value) where s.value=v_state) then
    v_match:=true; v_active_phase:=v_phase;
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
$function$;

CREATE OR REPLACE FUNCTION private.lookup_dme_dmepos_fee_reference(p_hcpcs_code text, p_date_of_service date, p_state_code text, p_jurisdiction_code text, p_category_code text, p_modifier_1 text DEFAULT NULL::text, p_modifier_2 text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'private'
AS $function$
declare
 v_code text:=upper(trim(coalesce(p_hcpcs_code,'')));
 v_state text:=upper(trim(coalesce(p_state_code,'')));
 v_jurisdiction text:=upper(trim(coalesce(p_jurisdiction_code,'')));
 v_category text:=upper(trim(coalesce(p_category_code,'')));
 v_fee private.dme_dmepos_fee_schedule%rowtype;
 v_release private.dme_rule_releases%rowtype;
 v_rate jsonb;
begin
 if v_code !~ '^[A-Z][0-9]{4}$' or p_date_of_service is null then
  return jsonb_build_object('status','not_evaluated','reason','Valid HCPCS code and date of service are required.');
 end if;
 if v_state !~ '^[A-Z]{2}$' or v_jurisdiction not in ('D','J','L') or v_category='' then
  return jsonb_build_object('status','not_evaluated','reason','State, fee jurisdiction and fee category are required. DMEvia will not infer a jurisdiction or category.');
 end if;
 select * into v_release from private.dme_rule_releases
 where release_version='CMS-DMEPOS-FEE-2027-01' and dataset_key='dmepos_fee_schedule'
 limit 1;
 if v_release.id is null or v_release.validation_status<>'validated' or v_release.automation_approval_status<>'approved' then
  return jsonb_build_object('status','not_evaluated','reason','CMS DMEPOS fee release is not validated for automated lookup.','source_version',coalesce(v_release.release_version,'CMS-DMEPOS-FEE-2027-01'),'source_url',v_release.source_url);
 end if;
 if v_release.effective_from is not null and p_date_of_service<v_release.effective_from then
  return jsonb_build_object('status','not_evaluated','reason','The available CMS fee release is not effective for this date of service.','release_effective_from',v_release.effective_from,'source_version',v_release.release_version,'source_url',v_release.source_url);
 end if;
 select * into v_fee from private.dme_dmepos_fee_schedule
 where release_id=v_release.id and hcpcs_code=v_code
 and jurisdiction_code=v_jurisdiction and category_code=v_category
 and modifier_1 is not distinct from nullif(upper(trim(coalesce(p_modifier_1,''))),'')
 and modifier_2 is not distinct from nullif(upper(trim(coalesce(p_modifier_2,''))),'')
 limit 1;
 if v_fee.id is null then
  return jsonb_build_object('status','not_evaluated','reason','No exact HCPCS/modifier/jurisdiction/category combination was found. No fallback combination was selected.','hcpcs_code',v_code,'state_code',v_state,'jurisdiction_code',v_jurisdiction,'category_code',v_category,'source_version',v_release.release_version,'source_url',v_release.source_url);
 end if;
 v_rate:=v_fee.state_rates->v_state;
 if v_rate is null then
  return jsonb_build_object('status','not_evaluated','reason','No state-specific rate exists for the supplied state in this fee combination.','hcpcs_code',v_code,'state_code',v_state,'jurisdiction_code',v_jurisdiction,'category_code',v_category,'source_version',v_release.release_version,'source_url',v_release.source_url);
 end if;
 return jsonb_build_object(
  'status','fee_reference_found',
  'reason','CMS DMEPOS fee-schedule reference only. This is not a coverage, medical-necessity, authorization, claim-acceptance or payment determination.',
  'hcpcs_code',v_code,'description',v_fee.description,'state_code',v_state,
  'jurisdiction_code',v_jurisdiction,'category_code',v_category,
  'modifier_1',v_fee.modifier_1,'modifier_2',v_fee.modifier_2,
  'updated_fee_schedule_amount',v_rate->'updated_fee_schedule_amount',
  'original_base_year_fee',v_rate->'original_base_year_fee',
  'rural_indicator',v_rate->'rural_indicator',
  'ceiling',v_fee.ceiling,'floor',v_fee.floor,'fee_status',v_fee.fee_status,
  'region_code',v_fee.region_code,'source_version',v_release.release_version,
  'source_url',v_release.source_url,'retrieved_at',v_release.retrieved_at,
  'pricing_is_coverage_determination',false
 );
end;
$function$;

CREATE OR REPLACE FUNCTION private.lookup_dme_mcd_lcd_references(p_hcpcs_code text, p_beneficiary_state text, p_date_of_service date)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'private'
AS $function$
declare
 v_code text:=upper(trim(coalesce(p_hcpcs_code,'')));
 v_state text:=upper(trim(coalesce(p_beneficiary_state,'')));
 v_release private.dme_rule_releases%rowtype;
 v_map_release private.dme_rule_releases%rowtype;
 v_jurisdiction text;
 v_results jsonb;
begin
 if coalesce(auth.jwt()->>'role','')<>'service_role' then raise exception 'service_role required'; end if;
 if v_code !~ '^[A-Z][0-9]{4}$' or v_state !~ '^[A-Z]{2}$' or p_date_of_service is null then
  return jsonb_build_object('status','not_evaluated','reason','A valid HCPCS Level II code, beneficiary state and date of service are required.');
 end if;
 select * into v_release from private.dme_rule_releases
 where source_key='cms_mcd_current_lcd' and validation_status='validated'
 order by retrieved_at desc limit 1;
 if v_release.id is null or v_release.validation_status<>'validated' or v_release.automation_approval_status<>'approved' then
  return jsonb_build_object('status','not_evaluated','reason','No validated CMS MCD LCD dataset is available.');
 end if;
 if v_release.retrieved_at is null or v_release.retrieved_at<now()-interval '14 days' then
  return jsonb_build_object('status','not_evaluated','reason','The latest validated CMS MCD LCD snapshot is older than 14 days and requires refresh/revalidation.','source_version',v_release.release_version,'retrieved_at',v_release.retrieved_at,'source_url',v_release.source_url);
 end if;
 select * into v_map_release from private.dme_rule_releases
 where source_key='cms_dme_mac_jurisdiction_map' and validation_status='validated'
 order by retrieved_at desc limit 1;
 if v_map_release.id is null or v_map_release.validation_status<>'validated' or v_map_release.automation_approval_status<>'approved' then
  return jsonb_build_object('status','not_evaluated','reason','State-to-DME-MAC mapping release is not validated.');
 end if;
 select dme_mac_jurisdiction into v_jurisdiction
 from private.dme_dme_mac_jurisdictions
 where release_id=v_map_release.id and state_code=v_state;
 if v_jurisdiction is null then
  return jsonb_build_object('status','not_evaluated','reason','No approved state-to-DME-MAC mapping exists for the supplied state.');
 end if;
 select jsonb_agg(jsonb_build_object(
  'lcd_id',d.lcd_id,'lcd_version',d.lcd_version,'title',d.title,'status',d.status,
  'revision_effective_date',d.revision_effective_date,'revision_end_date',d.revision_end_date,
  'source_url',d.source_url,'source_file_sha256',d.source_file_sha256,
  'jurisdiction',v_jurisdiction,'hcpc_code_version',h.hcpc_code_version,
  'hcpc_code_group',h.hcpc_code_group,'source_range',h.source_range
 ) order by d.lcd_id,d.lcd_version) into v_results
 from private.dme_mcd_lcd_hcpcs h
 join private.dme_mcd_lcd_documents d on d.id=h.lcd_document_id
 where d.release_id=v_release.id and d.status='A' and d.display_id is null
 and v_jurisdiction=any(d.dme_mac_jurisdictions) and h.hcpcs_code=v_code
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
  'source_url',v_release.source_url,'retrieved_at',v_release.retrieved_at,
  'documents',coalesce(v_results,'[]'::jsonb)
 );
end;
$function$;

CREATE OR REPLACE FUNCTION private.lookup_dme_pen_fee_reference(p_hcpcs_code text, p_date_of_service date, p_state_code text, p_modifier_1 text DEFAULT NULL::text, p_modifier_2 text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'private'
AS $function$
declare
 v_code text:=upper(trim(coalesce(p_hcpcs_code,'')));
 v_state text:=upper(trim(coalesce(p_state_code,'')));
 v_fee private.dme_pen_fee_schedule%rowtype;
 v_release private.dme_rule_releases%rowtype;
 v_rate jsonb;
begin
 if v_code !~ '^[A-Z][0-9]{4}$' or p_date_of_service is null or v_state !~ '^[A-Z]{2}$' then
  return jsonb_build_object('status','not_evaluated','reason','Valid HCPCS code, date of service and state are required.');
 end if;
 select * into v_release from private.dme_rule_releases where release_version='CMS-DMEPOS-PEN-2027-01' and dataset_key='dmepos_pen_fee_schedule' limit 1;
 if v_release.id is null or v_release.validation_status<>'validated' or v_release.automation_approval_status<>'approved' then
  return jsonb_build_object('status','not_evaluated','reason','CMS PEN fee release is not validated for automated lookup.','source_version',coalesce(v_release.release_version,'CMS-DMEPOS-PEN-2027-01'),'source_url',v_release.source_url);
 end if;
 if v_release.effective_from is not null and p_date_of_service<v_release.effective_from then
  return jsonb_build_object('status','not_evaluated','reason','The available CMS PEN release is not effective for this date of service.','release_effective_from',v_release.effective_from,'source_version',v_release.release_version,'source_url',v_release.source_url);
 end if;
 select * into v_fee from private.dme_pen_fee_schedule
 where release_id=v_release.id and hcpcs_code=v_code
 and modifier_1 is not distinct from nullif(upper(trim(coalesce(p_modifier_1,''))),'')
 and modifier_2 is not distinct from nullif(upper(trim(coalesce(p_modifier_2,''))),'')
 limit 1;
 if v_fee.id is null then
  return jsonb_build_object('status','not_evaluated','reason','No exact HCPCS/modifier combination was found in the CMS PEN fee schedule. No fallback combination was selected.','hcpcs_code',v_code,'source_version',v_release.release_version,'source_url',v_release.source_url);
 end if;
 v_rate:=v_fee.state_rates->v_state;
 if v_rate is null then
  return jsonb_build_object('status','not_evaluated','reason','No state-specific rate exists for the supplied state in this PEN fee combination.','hcpcs_code',v_code,'state_code',v_state,'source_version',v_release.release_version,'source_url',v_release.source_url);
 end if;
 return jsonb_build_object('status','pen_fee_reference_found','reason','CMS PEN fee-schedule reference only. This is not a coverage, medical-necessity, authorization, claim-acceptance or payment determination.','hcpcs_code',v_code,'description',v_fee.description,'state_code',v_state,'modifier_1',v_fee.modifier_1,'modifier_2',v_fee.modifier_2,'original_base_year_fee',v_rate->'original_base_year_fee','updated_fee_schedule_amount',v_rate->'updated_fee_schedule_amount','rural_indicator',v_rate->'rural_indicator','source_version',v_release.release_version,'source_url',v_release.source_url,'retrieved_at',v_release.retrieved_at,'pricing_is_coverage_determination',false);
end; $function$;