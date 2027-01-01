-- Select the latest effective applicable PA phase, not the first historical phase that matches.
do $$
declare
 v_def text;
 v_old text := 'v_match:=true; v_active_phase:=v_phase; exit;';
 v_new text := 'v_match:=true; v_active_phase:=v_phase;';
begin
 v_def:=pg_get_functiondef('private.evaluate_dme_prebill_pa_phase(text,date,text,text,text,text,text[])'::regprocedure);
 if (length(v_def)-length(replace(v_def,v_old,'')))/length(v_old) <> 2 then
  raise exception 'Expected two first-match exits in PA phase evaluator; migration aborted';
 end if;
 execute replace(v_def,v_old,v_new);
end $$;
revoke all on function private.evaluate_dme_prebill_pa_phase(text,date,text,text,text,text,text[]) from public,anon,authenticated;
grant execute on function private.evaluate_dme_prebill_pa_phase(text,date,text,text,text,text,text[]) to service_role;
