-- Exact-match CMS DMEPOS fee reference lookup. Service-role only; fails closed until release validation.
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
 if v_release.id is null or v_release.validation_status<>'validated' then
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
$function$
;
revoke all on function private.lookup_dme_dmepos_fee_reference(text,date,text,text,text,text,text) from public,anon,authenticated;
grant execute on function private.lookup_dme_dmepos_fee_reference(text,date,text,text,text,text,text) to service_role;
