create or replace function public.create_learning_assessment_attempt(p_user_id uuid, p_assessment_id uuid, p_max_attempts integer)
returns table(attempt_id uuid, attempt_no integer, attempt_status text, attempt_started_at timestamptz)
language plpgsql
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_existing public.learning_assessment_attempts%rowtype;
  v_count integer;
  v_next_attempt_no integer;
  v_new public.learning_assessment_attempts%rowtype;
begin
  if p_user_id is null or p_assessment_id is null then
    raise exception 'invalid_attempt_identity' using errcode='22023';
  end if;
  if p_max_attempts is not null and p_max_attempts < 1 then
    raise exception 'invalid_max_attempts' using errcode='22023';
  end if;

  perform pg_advisory_xact_lock(
    hashtextextended(p_user_id::text || ':' || p_assessment_id::text, 0)
  );

  select a.* into v_existing
    from public.learning_assessment_attempts as a
   where a.user_id=p_user_id and a.assessment_id=p_assessment_id
     and a.status='in_progress'
   order by a.attempt_no desc
   limit 1;

  if found then
    raise exception 'attempt_already_in_progress' using errcode='P0001';
  end if;

  select
    count(*) filter (where a.status <> 'voided')::integer,
    coalesce(max(a.attempt_no), 0) + 1
    into v_count, v_next_attempt_no
    from public.learning_assessment_attempts as a
   where a.user_id=p_user_id and a.assessment_id=p_assessment_id;

  if p_max_attempts is not null and v_count >= p_max_attempts then
    raise exception 'maximum_attempts_reached' using errcode='P0001';
  end if;

  insert into public.learning_assessment_attempts
    (user_id, assessment_id, attempt_no, status)
  values
    (p_user_id, p_assessment_id, v_next_attempt_no, 'in_progress')
  returning * into v_new;

  return query select v_new.id, v_new.attempt_no, v_new.status, v_new.started_at;
end;
$function$;
