create or replace function public.dmevia_import_mcd_lcd_documents_batch(p_release_version text,p_rows jsonb)
returns integer language plpgsql security definer set search_path=pg_catalog,private,public as $$
declare v_release_id uuid; v_count integer;
begin
 if coalesce(auth.jwt()->>'role','')<>'service_role' then raise exception 'service_role required'; end if;
 if jsonb_typeof(p_rows)<>'array' or jsonb_array_length(p_rows)>100 then raise exception 'Expected JSON array with at most 100 LCD documents'; end if;
 select id into v_release_id from private.dme_rule_releases where source_key='cms_mcd_current_lcd' and release_version=p_release_version and validation_status='received';
 if v_release_id is null then raise exception 'Target MCD release missing or not in received staging state'; end if;
 if exists(select 1 from jsonb_array_elements(p_rows) x where
  coalesce(x->>'lcd_id','')='' or coalesce(x->>'title','')='' or
  coalesce(x->>'status','') not in ('A','R','P') or
  coalesce(x->>'source_url','') not like 'https://%cms.gov/%' or
  coalesce(x->>'source_file_sha256','') !~ '^[a-f0-9]{64}$' or
  jsonb_typeof(coalesce(x->'dme_mac_jurisdictions','[]'::jsonb))<>'array')
 then raise exception 'Invalid LCD document staging row'; end if;
 insert into private.dme_mcd_lcd_documents
 (release_id,lcd_id,lcd_version,title,display_id,status,original_effective_date,determination_end_date,revision_effective_date,revision_end_date,date_retired,contractor_ids,contractor_numbers,dme_mac_jurisdictions,source_url,source_file_sha256)
 select v_release_id,x->>'lcd_id',(x->>'lcd_version')::integer,x->>'title',nullif(x->>'display_id',''),x->>'status',
 nullif(x->>'original_effective_date','')::date,nullif(x->>'determination_end_date','')::date,
 nullif(x->>'revision_effective_date','')::date,nullif(x->>'revision_end_date','')::date,
 nullif(x->>'date_retired','')::date,coalesce(x->'contractor_ids','[]'::jsonb),coalesce(x->'contractor_numbers','[]'::jsonb),
 array(select jsonb_array_elements_text(coalesce(x->'dme_mac_jurisdictions','[]'::jsonb))),x->>'source_url',x->>'source_file_sha256'
 from jsonb_array_elements(p_rows) x
 on conflict(release_id,lcd_id,lcd_version) do update set title=excluded.title,display_id=excluded.display_id,status=excluded.status,
 original_effective_date=excluded.original_effective_date,determination_end_date=excluded.determination_end_date,
 revision_effective_date=excluded.revision_effective_date,revision_end_date=excluded.revision_end_date,date_retired=excluded.date_retired,
 contractor_ids=excluded.contractor_ids,contractor_numbers=excluded.contractor_numbers,dme_mac_jurisdictions=excluded.dme_mac_jurisdictions,
 source_url=excluded.source_url,source_file_sha256=excluded.source_file_sha256;
 get diagnostics v_count=row_count; return v_count;
end;$$;

create or replace function public.dmevia_import_mcd_lcd_hcpcs_batch(p_release_version text,p_rows jsonb)
returns integer language plpgsql security definer set search_path=pg_catalog,private,public as $$
declare v_release_id uuid; v_count integer;
begin
 if coalesce(auth.jwt()->>'role','')<>'service_role' then raise exception 'service_role required'; end if;
 if jsonb_typeof(p_rows)<>'array' or jsonb_array_length(p_rows)>500 then raise exception 'Expected JSON array with at most 500 HCPCS associations'; end if;
 select id into v_release_id from private.dme_rule_releases where source_key='cms_mcd_current_lcd' and release_version=p_release_version and validation_status='received';
 if v_release_id is null then raise exception 'Target MCD release missing or not in received staging state'; end if;
 if exists(select 1 from jsonb_array_elements(p_rows) x where
  coalesce(x->>'hcpcs_code','') !~ '^[A-Z][0-9]{4}$' or coalesce(x->>'lcd_id','')='' or
  coalesce(x->>'source_url','') not like 'https://%cms.gov/%')
 then raise exception 'Only HCPCS Level II code associations and CMS source URLs are accepted'; end if;
 insert into private.dme_mcd_lcd_hcpcs(lcd_document_id,hcpcs_code,code_effective_date,code_end_date,source_url)
 select d.id,x->>'hcpcs_code',nullif(x->>'code_effective_date','')::date,nullif(x->>'code_end_date','')::date,x->>'source_url'
 from jsonb_array_elements(p_rows) x
 join private.dme_mcd_lcd_documents d on d.release_id=v_release_id and d.lcd_id=x->>'lcd_id' and d.lcd_version=(x->>'lcd_version')::integer
 on conflict(lcd_document_id,hcpcs_code,code_effective_date,code_end_date) do nothing;
 get diagnostics v_count=row_count; return v_count;
end;$$;
revoke all on function public.dmevia_import_mcd_lcd_documents_batch(text,jsonb) from public,anon,authenticated;
revoke all on function public.dmevia_import_mcd_lcd_hcpcs_batch(text,jsonb) from public,anon,authenticated;
grant execute on function public.dmevia_import_mcd_lcd_documents_batch(text,jsonb) to service_role;
grant execute on function public.dmevia_import_mcd_lcd_hcpcs_batch(text,jsonb) to service_role;
