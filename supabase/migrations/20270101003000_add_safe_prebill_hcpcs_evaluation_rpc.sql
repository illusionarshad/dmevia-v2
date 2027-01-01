-- Safe, service-role-only pre-bill lookup. No public/client execution.
create or replace function private.evaluate_dme_prebill_code(
  p_hcpcs_code text,
  p_date_of_service date,
  p_state_code text default null
) returns jsonb
language plpgsql
security definer
set search_path = pg_catalog, private
as $$
declare
  v_code private.dme_hcpcs_codes%rowtype;
  v_release private.dme_rule_releases%rowtype;
  v_pa record;
  v_result jsonb := jsonb_build_object(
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

  select * into v_release
  from private.dme_rule_releases
  where dataset_key='hcpcs_level_ii'
    and validation_status='validated'
    and (effective_from is null or effective_from <= p_date_of_service)
    and (effective_through is null or effective_through >= p_date_of_service)
  order by effective_from desc nulls last, retrieved_at desc
  limit 1;

  if v_release.id is null then return v_result; end if;

  select * into v_code
  from private.dme_hcpcs_codes
  where release_id=v_release.id and hcpcs_code=upper(trim(p_hcpcs_code))
    and (effective_from is null or effective_from <= p_date_of_service)
    and (effective_through is null or effective_through >= p_date_of_service)
  limit 1;

  if v_code.hcpcs_code is null then
    v_result := jsonb_set(v_result,'{reason}',to_jsonb('Code not found in the validated CMS release; confirm code set/version before billing.'::text));
    v_result := jsonb_set(v_result,'{checks}',jsonb_build_array(jsonb_build_object('check','hcpcs_validity','status','action_required','source_version',v_release.release_version,'source_url',v_release.source_url)));
    return v_result;
  end if;

  v_result := jsonb_build_object(
    'overall_status',case when v_code.code_status='active' then 'warning' else 'action_required' end,
    'reason','HCPCS code status checked against a validated CMS release. Other coverage and billing requirements remain to be evaluated.',
    'hcpcs_code',v_code.hcpcs_code,
    'description',coalesce(v_code.long_description,v_code.short_description),
    'date_of_service',p_date_of_service,
    'checks',jsonb_build_array(jsonb_build_object(
      'check','hcpcs_validity','status',case when v_code.code_status='active' then 'pass_limited' else 'action_required' end,
      'code_status',v_code.code_status,'source_version',v_release.release_version,
      'effective_from',v_code.effective_from,'effective_through',v_code.effective_through,
      'source_url',v_release.source_url,'retrieved_at',v_release.retrieved_at
    )),
    'disclaimer','A code-status pass does not establish coverage, medical necessity, authorization, correct modifiers, units, or payment.'
  );

  select h.hcpcs_code,h.phase_metadata,h.source_url,h.source_version,h.requirement_status
  into v_pa
  from private.dme_hcpcs_requirements h
  join private.dme_rule_releases r on r.id=h.release_id
  where h.hcpcs_code=upper(trim(p_hcpcs_code))
    and h.requirement_type='prior_authorization'
    and r.validation_status='validated'
    and (h.effective_from is null or h.effective_from<=p_date_of_service)
    and (h.effective_through is null or h.effective_through>=p_date_of_service)
  order by h.effective_from desc nulls last limit 1;

  if v_pa.hcpcs_code is null then
    v_result := jsonb_set(v_result,'{checks}',(v_result->'checks') || jsonb_build_array(jsonb_build_object('check','prior_authorization','status','not_evaluated','reason','No validated PA dataset available for this code/date.')));
  else
    v_result := jsonb_set(v_result,'{checks}',(v_result->'checks') || jsonb_build_array(jsonb_build_object('check','prior_authorization','status','warning','phase_metadata',v_pa.phase_metadata,'source_version',v_pa.source_version,'source_url',v_pa.source_url,'reason','PA applicability requires exact phase, state, and claim context review.')));
  end if;

  v_result := jsonb_set(v_result,'{overall_status}',to_jsonb('warning'::text));
  return v_result;
end;
$$;

revoke all on function private.evaluate_dme_prebill_code(text,date,text) from public, anon, authenticated;
grant execute on function private.evaluate_dme_prebill_code(text,date,text) to service_role;

update private.dme_rule_sources
set source_url='https://www.cms.gov/research-statistics-data-and-systems/monitoring-programs/medicare-ffs-compliance-programs/dmepos/downloads/dmepos_pa_required-prior-authorization-list.pdf',
    updated_at=now()
where source_key='cms_dmepos_prior_authorization';
