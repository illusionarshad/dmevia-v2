create or replace function public.admin_review_supplier_listing_claim(
  p_claim_id uuid, p_decision text, p_admin_id uuid, p_note text default null
) returns jsonb language plpgsql security definer set search_path = public, private as $$
declare
  c public.supplier_listing_claims%rowtype;
  loc_id uuid;
  now_at timestamptz := now();
begin
  if not exists (select 1 from public.dmevia_admins a where a.user_id = p_admin_id and a.role = 'admin') then
    raise exception 'Administrator access required' using errcode = '42501';
  end if;
  if p_decision not in ('approved','rejected','needs_information') then
    raise exception 'Invalid review decision' using errcode = '22023';
  end if;
  if p_decision <> 'approved' and nullif(btrim(coalesce(p_note,'')),'') is null then
    raise exception 'A review note is required' using errcode = '22023';
  end if;
  select * into c from public.supplier_listing_claims where id = p_claim_id for update;
  if not found then raise exception 'Claim not found' using errcode = 'P0002'; end if;
  if c.claim_status <> 'pending_review' then raise exception 'Claim is no longer awaiting review' using errcode = '40001'; end if;
  if p_decision = 'approved' then
    insert into public.supplier_locations (
      account_id,cms_provider_id,record_source,cms_record,approved_overrides,
      supplier_location_name,listing_status,claim_verification_status,
      claim_verified_at,claim_verified_by,approved_at,approved_by
    ) values (
      c.account_id,c.cms_provider_id,'cms',c.cms_record,'{}'::jsonb,
      coalesce(nullif(c.cms_record->>'businessname',''),nullif(c.cms_record->>'practicename','')),
      'approved','verified',now_at,p_admin_id,now_at,p_admin_id
    ) on conflict (cms_provider_id) do nothing returning id into loc_id;
    if loc_id is null then
      select id into loc_id from public.supplier_locations where cms_provider_id=c.cms_provider_id;
      if loc_id is null then raise exception 'Could not link CMS supplier location'; end if;
      if not exists (select 1 from public.supplier_locations where id=loc_id and account_id=c.account_id) then
        raise exception 'This CMS listing is already linked to another supplier account' using errcode = '23505';
      end if;
      update public.supplier_locations set claim_verification_status='verified',
        claim_verified_at=now_at,claim_verified_by=p_admin_id,updated_at=now_at where id=loc_id;
    end if;
  end if;
  update public.supplier_listing_claims set claim_status=p_decision,reviewed_by=p_admin_id,
    reviewed_at=now_at,admin_notes=nullif(btrim(coalesce(p_note,'')),''),
    rejection_reason=case when p_decision='rejected' then nullif(btrim(coalesce(p_note,'')),'') else null end,
    linked_location_id=case when p_decision='approved' then loc_id else linked_location_id end
  where id=p_claim_id;
  return jsonb_build_object('ok',true,'claim_id',p_claim_id,'claim_status',p_decision,'location_id',loc_id);
end; $$;
revoke all on function public.admin_review_supplier_listing_claim(uuid,text,uuid,text) from public,anon,authenticated;
grant execute on function public.admin_review_supplier_listing_claim(uuid,text,uuid,text) to service_role;