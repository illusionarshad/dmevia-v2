-- Make CMS LCD HCPCS association imports genuinely idempotent.
-- Source identity is LCD + HCPCS + CMS code version + CMS code group.
alter table private.dme_mcd_lcd_hcpcs drop constraint if exists dme_mcd_lcd_hcpcs_lcd_document_id_hcpcs_code_code_effective_key;
create unique index if not exists dme_mcd_lcd_hcpcs_source_identity_uidx
 on private.dme_mcd_lcd_hcpcs(lcd_document_id,hcpcs_code,hcpc_code_version,hcpc_code_group);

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
  coalesce(x->>'source_url','') not like 'https://%cms.gov/%' or
  nullif(x->>'hcpc_code_version','') is null or nullif(x->>'hcpc_code_group','') is null or
  nullif(x->>'source_range','') is null)
 then raise exception 'Only complete HCPCS Level II LCD association records are accepted'; end if;
 insert into private.dme_mcd_lcd_hcpcs
 (lcd_document_id,hcpcs_code,code_effective_date,code_end_date,hcpc_code_version,hcpc_code_group,source_last_updated,source_range,source_url)
 select d.id,x->>'hcpcs_code',null,null,(x->>'hcpc_code_version')::integer,(x->>'hcpc_code_group')::integer,
 nullif(x->>'source_last_updated','')::date,x->>'source_range',x->>'source_url'
 from jsonb_array_elements(p_rows) x
 join private.dme_mcd_lcd_documents d on d.release_id=v_release_id and d.lcd_id=x->>'lcd_id' and d.lcd_version=(x->>'lcd_version')::integer
 on conflict(lcd_document_id,hcpcs_code,hcpc_code_version,hcpc_code_group) do update set
 source_last_updated=excluded.source_last_updated,source_range=excluded.source_range,source_url=excluded.source_url;
 get diagnostics v_count=row_count; return v_count;
end;$$;
revoke all on function public.dmevia_import_mcd_lcd_hcpcs_batch(text,jsonb) from public,anon,authenticated;
grant execute on function public.dmevia_import_mcd_lcd_hcpcs_batch(text,jsonb) to service_role;