-- Add exact DMEPOS and PEN fee references to the limited pre-bill response.
drop function if exists public.dmevia_prebill_reference_check(uuid,text,date,text,text,text,date,text,date,text[]);
create function public.dmevia_prebill_reference_check(
 p_user_id uuid,p_hcpcs_code text,p_date_of_service date,p_state_code text,
 p_program_type text,p_claim_type text,p_pa_applicability_date date,
 p_pa_date_basis text,p_f2f_applicability_date date,p_modifiers text[],
 p_fee_jurisdiction_code text,p_fee_category_code text
) returns jsonb language plpgsql security definer set search_path=pg_catalog,private
as $$
declare
 v_code text:=upper(trim(coalesce(p_hcpcs_code,'')));
 v_state text:=upper(trim(coalesce(p_state_code,'')));
 v_now timestamptz:=now();
 v_code_result jsonb;v_pa_result jsonb;v_f2f_result jsonb;v_lcd_result jsonb;
 v_dmepos_fee jsonb;v_pen_fee jsonb;
begin
 if coalesce(auth.jwt()->>'role','')<>'service_role' then raise exception 'service_role required'; end if;
 if p_user_id is null then raise exception 'verified user required'; end if;
 if v_code !~ '^[A-Z][0-9]{4}$' or p_date_of_service is null or v_state !~ '^[A-Z]{2}$' then raise exception 'Valid HCPCS Level II code, date of service and two-letter state are required'; end if;
 if p_program_type is null or p_program_type not in ('original_medicare_ffs','medicare_advantage','medicaid','commercial','other') then raise exception 'Unsupported payer program type'; end if;
 if p_claim_type is null or p_claim_type not in ('purchase','rental') then raise exception 'Unsupported claim type'; end if;
 if p_pa_date_basis is null or p_pa_date_basis not in ('date_of_service','initial_delivery_date') or p_pa_applicability_date is null then raise exception 'Explicit PA applicability date and date basis are required'; end if;
 if (p_claim_type='purchase' and (p_pa_date_basis<>'date_of_service' or p_pa_applicability_date<>p_date_of_service))
 or (p_claim_type='rental' and p_pa_date_basis<>'initial_delivery_date') then raise exception 'PA date basis must be date of service for purchase or initial delivery date for rental'; end if;
 if p_f2f_applicability_date is null then raise exception 'F2F/WOPD applicability date is required'; end if;
 if coalesce(array_length(p_modifiers,1),0)>8 or exists(select 1 from unnest(coalesce(p_modifiers,'{}'::text[])) m where m !~ '^[A-Z0-9]{2}$') then raise exception 'Modifiers must be two-character alphanumeric codes'; end if;
 if p_fee_jurisdiction_code is not null and upper(trim(p_fee_jurisdiction_code)) not in ('D','J','L') then raise exception 'CMS DMEPOS fee jurisdiction must be D, J or L'; end if;
 if p_fee_category_code is not null and upper(trim(p_fee_category_code)) !~ '^[A-Z]{2}$' then raise exception 'CMS DMEPOS fee category must be a two-letter code'; end if;
 perform pg_advisory_xact_lock(hashtext(p_user_id::text));
 delete from private.dme_prebill_request_log where requested_at<v_now-interval '2 days';
 if (select count(*) from private.dme_prebill_request_log where user_id=p_user_id and requested_at>v_now-interval '1 minute')>=30 then raise exception 'Pre-bill check rate limit exceeded; wait one minute'; end if;
 insert into private.dme_prebill_request_log(user_id,requested_at) values(p_user_id,v_now);
 v_code_result:=private.evaluate_dme_prebill_code(v_code,p_date_of_service,v_state);
 v_pa_result:=private.evaluate_dme_prebill_pa_phase(v_code,p_pa_applicability_date,v_state,p_program_type,p_claim_type,p_pa_date_basis,p_modifiers);
 v_f2f_result:=private.evaluate_dme_f2f_wopd_list_membership(v_code,p_f2f_applicability_date);
 v_lcd_result:=private.lookup_dme_mcd_lcd_references(v_code,v_state,p_date_of_service);
 v_dmepos_fee:=private.lookup_dme_dmepos_fee_reference(v_code,p_date_of_service,v_state,p_fee_jurisdiction_code,p_fee_category_code,p_modifiers[1],p_modifiers[2]);
 v_pen_fee:=private.lookup_dme_pen_fee_reference(v_code,p_date_of_service,v_state,p_modifiers[1],p_modifiers[2]);
 return jsonb_build_object('overall_status','not_evaluated','hcpcs',v_code_result,'prior_authorization',v_pa_result,
 'face_to_face_wopd',v_f2f_result,'lcd_references',v_lcd_result,
 'fee_schedule_references',jsonb_build_object('dmepos',v_dmepos_fee,'pen',v_pen_fee),
 'disclaimer','This limited reference check is not a coverage, medical-necessity, claim-acceptance, reimbursement or payment determination. Fee amounts are pricing references only. CMS fee jurisdiction and category are explicit user inputs and are never inferred. Not evaluated means the applicable source or required context is not approved or available. No PHI should be submitted.');
end; $$;
revoke all on function public.dmevia_prebill_reference_check(uuid,text,date,text,text,text,date,text,date,text[],text,text) from public,anon,authenticated;
grant execute on function public.dmevia_prebill_reference_check(uuid,text,date,text,text,text,date,text,date,text[],text,text) to service_role;
