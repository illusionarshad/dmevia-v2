-- Reconcile the deployed assessment runtime fixes with the repository migration history.
create or replace function public.create_learning_assessment_attempt(
  p_user_id uuid,
  p_assessment_id uuid,
  p_max_attempts integer
)
returns table(
  attempt_id uuid,
  attempt_no integer,
  attempt_status text,
  attempt_started_at timestamptz
)
language plpgsql
set search_path to 'pg_catalog','public'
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
  order by a.attempt_no desc limit 1;
  if found then
    raise exception 'attempt_already_in_progress' using errcode='P0001';
  end if;
  select count(*) filter(where a.status <> 'voided')::integer,
         coalesce(max(a.attempt_no),0)+1
    into v_count,v_next_attempt_no
  from public.learning_assessment_attempts as a
  where a.user_id=p_user_id and a.assessment_id=p_assessment_id;
  if p_max_attempts is not null and v_count >= p_max_attempts then
    raise exception 'maximum_attempts_reached' using errcode='P0001';
  end if;
  insert into public.learning_assessment_attempts(user_id,assessment_id,attempt_no,status)
  values(p_user_id,p_assessment_id,v_next_attempt_no,'in_progress')
  returning * into v_new;
  return query select v_new.id,v_new.attempt_no,v_new.status,v_new.started_at;
end;
$function$;

create or replace function public.commit_learning_assessment_submission(
  p_attempt_id uuid,
  p_user_id uuid,
  p_responses jsonb,
  p_score numeric,
  p_passed boolean,
  p_lesson_id uuid,
  p_enrollment_id uuid
)
returns jsonb
language plpgsql
set search_path to 'pg_catalog','public'
as $function$
declare
  v_attempt public.learning_assessment_attempts%rowtype;
  v_course_id uuid;
  v_assessment_lesson_id uuid;
  v_enrollment public.learning_enrollments%rowtype;
  v_now timestamptz := now();
begin
  if p_user_id is null or p_attempt_id is null or p_lesson_id is null
     or p_enrollment_id is null or p_score is null or p_passed is null
     or jsonb_typeof(p_responses) <> 'array'
     or p_score < 0 or p_score > 100 then
    raise exception 'invalid_assessment_submission' using errcode='22023';
  end if;
  select a.lesson_id,l.course_id
    into v_assessment_lesson_id,v_course_id
  from public.learning_assessment_attempts aa
  join public.learning_assessments a on a.id=aa.assessment_id
  join public.learning_lessons l on l.id=a.lesson_id
  join public.learning_courses c on c.id=l.course_id
  where aa.id=p_attempt_id and aa.user_id=p_user_id
    and a.status='published' and l.status='published' and c.status='published';
  if not found or v_assessment_lesson_id<>p_lesson_id then
    raise exception 'assessment_lesson_or_publication_mismatch' using errcode='P0002';
  end if;
  select * into v_enrollment
  from public.learning_enrollments
  where id=p_enrollment_id and user_id=p_user_id and course_id=v_course_id
  for update;
  if not found or v_enrollment.enrollment_status not in ('active','completed') then
    raise exception 'eligible_enrollment_not_found' using errcode='P0002';
  end if;
  update public.learning_assessment_attempts
     set status='scored',score=p_score,passed=p_passed,
         submitted_at=v_now,scored_at=v_now,scoring_version='exact_set_v1'
   where id=p_attempt_id and user_id=p_user_id and status='in_progress'
   returning * into v_attempt;
  if not found then
    raise exception 'attempt_not_in_progress_or_not_owned' using errcode='P0002';
  end if;
  insert into public.learning_assessment_responses(attempt_id,question_id,selected_option_keys)
  select p_attempt_id,(item->>'question_id')::uuid,item->'selected_option_keys'
  from jsonb_array_elements(p_responses) as item;
  if p_passed then
    insert into public.learning_progress
      (user_id,lesson_id,progress_status,percent_complete,
       first_started_at,last_accessed_at,completed_at,last_assessment_attempt_id)
    values
      (p_user_id,p_lesson_id,'completed',100,v_now,v_now,v_now,p_attempt_id)
    on conflict(user_id,lesson_id) do update
      set progress_status='completed',
          percent_complete=100,
          last_accessed_at=v_now,
          completed_at=coalesce(public.learning_progress.completed_at,v_now),
          last_assessment_attempt_id=p_attempt_id;
  end if;
  perform public.learning_refresh_course_completion(p_user_id,v_course_id);
  return jsonb_build_object(
    'id',v_attempt.id,'attempt_no',v_attempt.attempt_no,'status',v_attempt.status,
    'score',v_attempt.score,'passed',v_attempt.passed,'submitted_at',v_attempt.submitted_at
  );
end;
$function$;

create or replace function public.learning_get_assessment_keys(p_question_ids uuid[])
returns table(question_id uuid,correct_option_keys jsonb,rationale text)
language plpgsql
security definer
set search_path to 'pg_catalog'
as $function$
begin
  if auth.role() <> 'service_role' then
    raise insufficient_privilege using message='service_role_required';
  end if;
  return query
    select k.question_id,k.correct_option_keys,k.rationale
    from private.learning_question_keys k
    where k.question_id=any(p_question_ids);
end;
$function$;
revoke all on function public.learning_get_assessment_keys(uuid[]) from public,anon,authenticated;
grant execute on function public.learning_get_assessment_keys(uuid[]) to service_role;
