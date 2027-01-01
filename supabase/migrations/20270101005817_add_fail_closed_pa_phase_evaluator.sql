-- Internal PA phase evaluator. Service-role only; fails closed until the CMS PA release and row are approved.
undefined
revoke all on function private.evaluate_dme_prebill_pa_phase(text,date,text,text,text,text[]) from public,anon,authenticated;
grant execute on function private.evaluate_dme_prebill_pa_phase(text,date,text,text,text,text[]) to service_role;
