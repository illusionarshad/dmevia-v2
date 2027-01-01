-- Count JSONB object keys with jsonb_object_keys for compatibility.
CREATE OR REPLACE FUNCTION public.dmevia_import_pen_fee_batch(p_release_version text, p_rows jsonb)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'private'
AS $function$
declare v_release_id uuid; v_count integer;
begin
 if coalesce(auth.jwt()->>'role','')<>'service_role' then raise exception 'service_role required'; end if;
 if jsonb_typeof(p_rows)<>'array' or jsonb_array_length(p_rows)>100 then raise exception 'Expected JSON array of at most 100 PEN fee rows'; end if;
 select id into v_release_id from private.dme_rule_releases where release_version=p_release_version and source_key='cms_dmepos_fee_schedule' and dataset_key='dmepos_pen_fee_schedule' and validation_status='received' for update;
 if v_release_id is null then raise exception 'PEN release not found or not in received state'; end if;
 insert into private.dme_pen_fee_schedule(release_id,hcpcs_code,modifier_1,modifier_2,state_rates,description,source_row)
 select v_release_id,upper(trim(x.hcpcs_code)),nullif(upper(trim(x.modifier_1)),''),nullif(upper(trim(x.modifier_2)),''),x.state_rates,trim(x.description),coalesce(x.source_row,'{}'::jsonb)
 from jsonb_to_recordset(p_rows) as x(hcpcs_code text,modifier_1 text,modifier_2 text,state_rates jsonb,description text,source_row jsonb)
 where upper(trim(x.hcpcs_code)) ~ '^[A-Z][0-9]{4}$'
 and jsonb_typeof(x.state_rates)='object'
 and (select count(*) from jsonb_object_keys(x.state_rates))=53
 and nullif(trim(x.description),'') is not null
 on conflict(release_id,hcpcs_code,(coalesce(modifier_1,'')),(coalesce(modifier_2,'')))
 do update set state_rates=excluded.state_rates,description=excluded.description,source_row=excluded.source_row,updated_at=now();
 get diagnostics v_count=row_count; return v_count;
end; $function$
;

revoke all on function public.dmevia_import_pen_fee_batch(text,jsonb) from public,anon,authenticated;
grant execute on function public.dmevia_import_pen_fee_batch(text,jsonb) to service_role;
