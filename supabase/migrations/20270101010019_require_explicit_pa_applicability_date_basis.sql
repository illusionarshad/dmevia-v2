-- Fail-closed, service-role-only CMS PA phase evaluator.
-- Rental claims must pass the initial delivery date as the applicability date.
undefined
revoke all on function private.evaluate_dme_prebill_pa_phase(text,date,text,text,text,text,text[]) from public,anon,authenticated;
grant execute on function private.evaluate_dme_prebill_pa_phase(text,date,text,text,text,text,text[]) to service_role;
