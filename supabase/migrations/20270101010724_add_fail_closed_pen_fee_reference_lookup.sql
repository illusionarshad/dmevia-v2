-- Exact-match CMS PEN fee reference lookup. Service-role only; fails closed until release validation.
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
 if v_release.id is null or v_release.validation_status<>'validated' then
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
end; $function$
;
revoke all on function private.lookup_dme_pen_fee_reference(text,date,text,text,text) from public,anon,authenticated;
grant execute on function private.lookup_dme_pen_fee_reference(text,date,text,text,text) to service_role;
