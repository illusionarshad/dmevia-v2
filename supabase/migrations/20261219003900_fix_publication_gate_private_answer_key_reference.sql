do $fix$
declare v_definition text;
begin
  v_definition:=pg_get_functiondef('public.learning_enforce_publication_readiness()'::regprocedure);
  if position('public.learning_question_keys' in v_definition)>0 then
    v_definition:=replace(v_definition,'public.learning_question_keys','private.learning_question_keys');
    execute v_definition;
  end if;
end;
$fix$;
