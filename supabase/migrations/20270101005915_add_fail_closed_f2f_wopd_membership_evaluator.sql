-- Internal CMS F2F/WOPD list-membership evaluator. Service-role only; fails closed until the release and requirement row are approved.
undefined
revoke all on function private.evaluate_dme_f2f_wopd_list_membership(text,date) from public,anon,authenticated;
grant execute on function private.evaluate_dme_f2f_wopd_list_membership(text,date) to service_role;
