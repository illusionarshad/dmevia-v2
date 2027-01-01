create or replace function public.dmevia_block_dme_release_automation(p_release_version text)
returns integer language plpgsql security definer
set search_path=pg_catalog,public,private as $function$
declare v_count integer;
begin
  if auth.role()<>'service_role' then raise insufficient_privilege using message='service_role_required'; end if;
  update private.dme_rule_releases
  set automation_approval_status='blocked',automation_approval_scope=null,
      automation_approved_at=null,automation_approved_by=null,
      automation_approval_notes='Approval reset because the source release was re-imported; fresh validation and approval are required.'
  where release_version=p_release_version;
  get diagnostics v_count=row_count;
  return v_count;
end;
$function$;
revoke all on function public.dmevia_block_dme_release_automation(text) from public,anon,authenticated;
grant execute on function public.dmevia_block_dme_release_automation(text) to service_role;