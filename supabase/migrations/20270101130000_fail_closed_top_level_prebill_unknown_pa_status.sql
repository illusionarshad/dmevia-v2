-- Prevent the top-level limited pre-bill evaluator from treating an unapproved PA row as an evaluated warning.
-- An unknown or otherwise non-active requirement remains not_evaluated.
do $$
declare
 v_def text;
 v_old text := $old$  else
    v_result := jsonb_set(v_result,'{checks}',(v_result->'checks') || jsonb_build_array(jsonb_build_object('check','prior_authorization','status','warning','phase_metadata',v_pa.phase_metadata,'source_version',v_pa.source_version,'source_url',v_pa.source_url,'reason','PA applicability requires exact phase, state, and claim context review.')));
  end if;$old$;
 v_new text := $new$  elsif v_pa.requirement_status <> 'active' then
    v_result := jsonb_set(v_result,'{checks}',(v_result->'checks') || jsonb_build_array(jsonb_build_object('check','prior_authorization','status','not_evaluated','requirement_status',v_pa.requirement_status,'phase_metadata',v_pa.phase_metadata,'source_version',v_pa.source_version,'source_url',v_pa.source_url,'reason','PA requirement row is not approved as active; no PA conclusion is made.')));
  else
    v_result := jsonb_set(v_result,'{checks}',(v_result->'checks') || jsonb_build_array(jsonb_build_object('check','prior_authorization','status','warning','phase_metadata',v_pa.phase_metadata,'source_version',v_pa.source_version,'source_url',v_pa.source_url,'reason','PA applicability requires exact phase, state, and claim context review.')));
  end if;$new$;
begin
 v_def:=pg_get_functiondef('private.evaluate_dme_prebill_code(text,date,text)'::regprocedure);
 if position(v_old in v_def)=0 then raise exception 'Expected PA status branch not found; migration aborted'; end if;
 execute replace(v_def,v_old,v_new);
end $$;
revoke all on function private.evaluate_dme_prebill_code(text,date,text) from public,anon,authenticated;
grant execute on function private.evaluate_dme_prebill_code(text,date,text) to service_role;
