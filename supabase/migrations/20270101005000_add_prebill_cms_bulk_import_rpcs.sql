alter table private.dme_dmepos_fee_schedule
  add column if not exists original_base_year_fee numeric(12,2),
  add column if not exists updated_fee_schedule_amount numeric(12,2),
  add column if not exists fee_status text,
  add column if not exists region_code text,
  add column if not exists gap_fill_indicator text,
  add column if not exists pricing_change_indicator text,
  add column if not exists rural_indicator text;

create or replace function public.dmevia_import_hcpcs_batch(p_release_version text,p_rows jsonb)
returns integer language plpgsql security definer set search_path=pg_catalog,private as $$
declare v_release_id uuid; v_count integer;
begin
 if coalesce(auth.jwt()->>'role','') <> 'service_role' then raise exception 'service_role required'; end if;
 if jsonb_typeof(p_rows)<>'array' or jsonb_array_length(p_rows)>1000 then raise exception 'Expected JSON array of at most 1000 rows'; end if;
 select id into v_release_id from private.dme_rule_releases where release_version=p_release_version and source_key='cms_hcpcs_quarterly' and validation_status='received' for update;
 if v_release_id is null then raise exception 'HCPCS release not found or not in received state'; end if;
 insert into private.dme_hcpcs_codes(release_id,hcpcs_code,short_description,long_description,code_status,effective_from,effective_through,action_code,source_row)
 select v_release_id,upper(trim(x.hcpcs_code)),nullif(trim(x.short_description),''),nullif(trim(x.long_description),''),
 case when x.effective_through is not null and x.effective_through<date '2027-01-01' then 'terminated' else 'active' end,
 x.effective_from,x.effective_through,x.action_code,coalesce(x.source_row,'{}'::jsonb)
 from jsonb_to_recordset(p_rows) as x(hcpcs_code text,short_description text,long_description text,effective_from date,effective_through date,action_code text,source_row jsonb)
 where upper(trim(x.hcpcs_code)) ~ '^[A-Z][A-Z0-9]{4}$'
 on conflict(release_id,hcpcs_code) do update set short_description=excluded.short_description,long_description=excluded.long_description,code_status=excluded.code_status,effective_from=excluded.effective_from,effective_through=excluded.effective_through,action_code=excluded.action_code,source_row=excluded.source_row;
 get diagnostics v_count=row_count; return v_count;
end; $$;

create or replace function public.dmevia_import_fee_batch(p_release_version text,p_rows jsonb)
returns integer language plpgsql security definer set search_path=pg_catalog,private as $$
declare v_release_id uuid; v_count integer;
begin
 if coalesce(auth.jwt()->>'role','') <> 'service_role' then raise exception 'service_role required'; end if;
 if jsonb_typeof(p_rows)<>'array' or jsonb_array_length(p_rows)>500 then raise exception 'Expected JSON array of at most 500 rows'; end if;
 select id into v_release_id from private.dme_rule_releases where release_version=p_release_version and source_key='cms_dmepos_fee_schedule' and validation_status='received' for update;
 if v_release_id is null then raise exception 'Fee release not found or not in received state'; end if;
 insert into private.dme_dmepos_fee_schedule(release_id,hcpcs_code,modifier_1,modifier_2,jurisdiction_code,category_code,ceiling,floor,original_base_year_fee,updated_fee_schedule_amount,fee_status,region_code,gap_fill_indicator,pricing_change_indicator,rural_indicator,state_rates,description,source_row)
 select v_release_id,upper(trim(x.hcpcs_code)),nullif(trim(x.modifier_1),''),nullif(trim(x.modifier_2),''),x.jurisdiction_code,x.category_code,x.ceiling,x.floor,x.original_base_year_fee,x.updated_fee_schedule_amount,x.fee_status,x.region_code,x.gap_fill_indicator,x.pricing_change_indicator,x.rural_indicator,coalesce(x.state_rates,'{}'::jsonb),nullif(trim(x.description),''),coalesce(x.source_row,'{}'::jsonb)
 from jsonb_to_recordset(p_rows) as x(hcpcs_code text,modifier_1 text,modifier_2 text,jurisdiction_code text,category_code text,ceiling numeric,floor numeric,original_base_year_fee numeric,updated_fee_schedule_amount numeric,fee_status text,region_code text,gap_fill_indicator text,pricing_change_indicator text,rural_indicator text,state_rates jsonb,description text,source_row jsonb)
 where upper(trim(x.hcpcs_code)) ~ '^[A-Z][A-Z0-9]{4}$'
 on conflict (release_id,hcpcs_code,(coalesce(modifier_1,'')),(coalesce(modifier_2,'')),jurisdiction_code,category_code)
 do update set ceiling=excluded.ceiling,floor=excluded.floor,original_base_year_fee=excluded.original_base_year_fee,updated_fee_schedule_amount=excluded.updated_fee_schedule_amount,fee_status=excluded.fee_status,region_code=excluded.region_code,gap_fill_indicator=excluded.gap_fill_indicator,pricing_change_indicator=excluded.pricing_change_indicator,rural_indicator=excluded.rural_indicator,state_rates=excluded.state_rates,description=excluded.description,source_row=excluded.source_row;
 get diagnostics v_count=row_count; return v_count;
end; $$;

revoke all on function public.dmevia_import_hcpcs_batch(text,jsonb) from public,anon,authenticated;
revoke all on function public.dmevia_import_fee_batch(text,jsonb) from public,anon,authenticated;
grant execute on function public.dmevia_import_hcpcs_batch(text,jsonb) to service_role;
grant execute on function public.dmevia_import_fee_batch(text,jsonb) to service_role;