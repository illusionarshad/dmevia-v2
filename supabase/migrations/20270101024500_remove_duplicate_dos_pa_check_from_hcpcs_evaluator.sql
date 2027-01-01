create or replace function private.evaluate_dme_prebill_code(
 p_hcpcs_code text,
 p_date_of_service date,
 p_state_code text default null
) returns jsonb
language plpgsql
security definer
set search_path to 'pg_catalog','private'
as $function$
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
 if v_release.id is null then return v_result; end if;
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
revoke all on function private.evaluate_dme_prebill_code(text,date,text) from public,anon,authenticated;
grant execute on function private.evaluate_dme_prebill_code(text,date,text) to service_role;