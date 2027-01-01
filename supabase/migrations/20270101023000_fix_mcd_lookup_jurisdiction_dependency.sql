insert into private.dme_rule_releases
(source_key,issuer,dataset_key,release_version,publication_date,effective_from,source_document_id,source_file_name,source_url,retrieved_at,checksum_sha256,parser_version,validation_status,validation_notes,metadata)
values
('cms_mcd_current_lcd','CMS','mcd_lcd','CMS-MCD-LCD-2026-12-27',date '2026-12-31',date '2026-12-27','CMS-MCD-CURRENT-LCD-2026-12-27','current_lcd.zip','https://downloads.cms.gov/medicare-coverage-database/downloads/exports/current_lcd.zip',now(),null,'mcd-lcd-v1','received','Release registered only. ZIP not yet downloaded, parsed, reconciled or approved.',jsonb_build_object('data_as_of','2026-12-27','released','2026-12-31','scope','DME MAC LCD metadata and HCPCS Level II identifiers only','cpt_content_excluded',true))
on conflict (source_key,release_version) do nothing;

create or replace function private.lookup_dme_mcd_lcd_references(
 p_hcpcs_code text,p_beneficiary_state text,p_date_of_service date
) returns jsonb
language plpgsql security definer set search_path=pg_catalog,private
as $function$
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
 where source_key='cms_mcd_current_lcd' and release_version='CMS-MCD-LCD-2026-12-27' order by retrieved_at desc limit 1;
 if v_release.id is null or v_release.validation_status<>'validated' then
  return jsonb_build_object('status','not_evaluated','reason','CMS MCD LCD dataset is not validated for automated references.','source_version',coalesce(v_release.release_version,'CMS-MCD-LCD-2026-12-27'),'source_url',v_release.source_url);
 end if;
 select * into v_map_release from private.dme_rule_releases
 where source_key='cms_dme_mac_jurisdiction_map' and validation_status='validated'
 order by retrieved_at desc limit 1;
 if v_map_release.id is null then
  return jsonb_build_object('status','not_evaluated','reason','State-to-DME-MAC mapping release is not validated.');
 end if;
 select dme_mac_jurisdiction into v_jurisdiction from private.dme_dme_mac_jurisdictions
 where release_id=v_map_release.id and state_code=v_state;
 if v_jurisdiction is null then
  return jsonb_build_object('status','not_evaluated','reason','No approved state-to-DME-MAC mapping exists for the supplied state.');
 end if;
 select jsonb_agg(jsonb_build_object('lcd_id',d.lcd_id,'lcd_version',d.lcd_version,'title',d.title,'status',d.status,
 'revision_effective_date',d.revision_effective_date,'revision_end_date',d.revision_end_date,
 'source_url',d.source_url,'source_file_sha256',d.source_file_sha256,'jurisdiction',v_jurisdiction)
 order by d.lcd_id,d.lcd_version) into v_results
 from private.dme_mcd_lcd_hcpcs h join private.dme_mcd_lcd_documents d on d.id=h.lcd_document_id
 where d.release_id=v_release.id and d.status='A' and d.display_id is null
 and v_jurisdiction=any(d.dme_mac_jurisdictions) and h.hcpcs_code=v_code
 and (h.code_effective_date is null or h.code_effective_date<=p_date_of_service)
 and (h.code_end_date is null or h.code_end_date>=p_date_of_service)
 and (d.revision_effective_date is null or d.revision_effective_date<=p_date_of_service)
 and (d.revision_end_date is null or d.revision_end_date>=p_date_of_service)
 and (d.original_effective_date is null or d.original_effective_date<=p_date_of_service)
 and (d.determination_end_date is null or d.determination_end_date>=p_date_of_service);
 return jsonb_build_object('status',case when v_results is null then 'no_document_reference_found' else 'document_references_found' end,
 'coverage_determination','not_provided',
 'reason',case when v_results is null then 'No matching active DME MAC LCD code reference was found in the validated CMS snapshot. This does not establish noncoverage.' else 'Matching DME MAC LCD reference(s) found. Review the official LCD and all applicable criteria; code association alone is not a coverage determination.' end,
 'hcpcs_code',v_code,'beneficiary_state',v_state,'date_of_service',p_date_of_service,'dme_mac_jurisdiction',v_jurisdiction,
 'source_version',v_release.release_version,'source_url',v_release.source_url,'documents',coalesce(v_results,'[]'::jsonb));
end;$function$;
revoke all on function private.lookup_dme_mcd_lcd_references(text,text,date) from public,anon,authenticated;
grant execute on function private.lookup_dme_mcd_lcd_references(text,text,date) to service_role;
