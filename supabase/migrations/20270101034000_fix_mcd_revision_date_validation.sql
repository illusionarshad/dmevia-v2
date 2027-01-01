create or replace function public.dmevia_import_mcd_lcd_revision_history_batch(p_release_version text,p_rows jsonb)
returns integer language plpgsql security definer set search_path=pg_catalog,private,public as $$
declare v_release_id uuid; v_count integer;
begin
 if coalesce(auth.jwt()->>'role','')<>'service_role' then raise exception 'service_role required'; end if;
 if jsonb_typeof(p_rows)<>'array' or jsonb_array_length(p_rows)>200 then raise exception 'Expected at most 200 revision history dates'; end if;
 select id into v_release_id from private.dme_rule_releases where source_key='cms_mcd_current_lcd' and release_version=p_release_version and validation_status='received';
 if v_release_id is null then raise exception 'MCD release missing or not received'; end if;
 if exists(select 1 from jsonb_array_elements(p_rows) x where coalesce(x->>'revision_date','') !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' or coalesce(x->>'source_url','') not like 'https://%cms.gov/%' or nullif(x->>'revision_number','') is null) then raise exception 'Invalid LCD revision history date'; end if;
 insert into private.dme_mcd_lcd_revision_history(lcd_document_id,revision_number,revision_date,source_last_updated,source_url)
 select d.id,(x->>'revision_number')::integer,(x->>'revision_date')::date,nullif(x->>'source_last_updated','')::date,x->>'source_url'
 from jsonb_array_elements(p_rows) x join private.dme_mcd_lcd_documents d on d.release_id=v_release_id and d.lcd_id=x->>'lcd_id' and d.lcd_version=(x->>'lcd_version')::integer
 on conflict(lcd_document_id,revision_number,revision_date) do update set source_last_updated=excluded.source_last_updated,source_url=excluded.source_url;
 get diagnostics v_count=row_count; return v_count;
end;$$;
revoke all on function public.dmevia_import_mcd_lcd_revision_history_batch(text,jsonb) from public,anon,authenticated;
grant execute on function public.dmevia_import_mcd_lcd_revision_history_batch(text,jsonb) to service_role;