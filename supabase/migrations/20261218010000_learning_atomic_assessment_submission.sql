-- Entitlement predicate uses caller privileges and subscriptions RLS.
create or replace function public.has_active_learning_entitlement()
returns boolean
language sql
stable
security invoker
set search_path = pg_catalog, public
as $$
  select exists (
    select 1 from public.subscriptions s
    where s.user_id = auth.uid()
      and s.paddle_environment = 'live'
      and s.plan_name in ('Basic', 'Professional', 'Enterprise')
      and s.subscription_status in ('active', 'trialing')
      and s.current_period_end > now()
  );
$$;
revoke all on function public.has_active_learning_entitlement() from public;
revoke all on function public.has_active_learning_entitlement() from anon;
grant execute on function public.has_active_learning_entitlement() to authenticated;

-- Atomic commit: one transaction covers attempt state, responses, progress and enrollment.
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
security invoker
set search_path = pg_catalog, public
as $$
declare
  v_attempt public.learning_assessment_attempts%rowtype;
  v_course_id uuid;
  v_now timestamptz := now();
  v_total_lessons integer;
  v_completed_lessons integer;
begin
  if jsonb_typeof(p_responses) <> 'array' then
    raise exception 'responses_must_be_array' using errcode = '22023';
  end if;
  update public.learning_assessment_attempts
     set status='scored', score=p_score, passed=p_passed,
         submitted_at=v_now, scored_at=v_now, scoring_version='exact_set_v1'
   where id=p_attempt_id and user_id=p_user_id and status='in_progress'
   returning * into v_attempt;
  if not found then
    raise exception 'attempt_not_in_progress_or_not_owned' using errcode = 'P0002';
  end if;
  insert into public.learning_assessment_responses(attempt_id,question_id,selected_option_keys)
  select p_attempt_id,(item->>'question_id')::uuid,
         array(select jsonb_array_elements_text(item->'selected_option_keys'))
    from jsonb_array_elements(p_responses) as item;
  if p_passed then
    select course_id into v_course_id from public.learning_lessons where id=p_lesson_id;
    if v_course_id is null then raise exception 'lesson_not_found' using errcode='P0002'; end if;
    insert into public.learning_progress
      (user_id,lesson_id,progress_status,percent_complete,first_started_at,last_accessed_at,completed_at,last_assessment_attempt_id)
    values (p_user_id,p_lesson_id,'completed',100,v_now,v_now,v_now,p_attempt_id)
    on conflict (user_id,lesson_id) do update
      set progress_status='completed',percent_complete=100,last_accessed_at=v_now,
          completed_at=coalesce(public.learning_progress.completed_at,v_now),
          last_assessment_attempt_id=p_attempt_id;
    select count(*) into v_total_lessons from public.learning_lessons
      where course_id=v_course_id and status='published';
    select count(*) into v_completed_lessons
      from public.learning_progress lp join public.learning_lessons l on l.id=lp.lesson_id
     where lp.user_id=p_user_id and lp.progress_status='completed'
       and l.course_id=v_course_id and l.status='published';
    if v_total_lessons>0 and v_completed_lessons>=v_total_lessons then
      update public.learning_enrollments set enrollment_status='completed',
        completed_at=coalesce(completed_at,v_now)
       where id=p_enrollment_id and user_id=p_user_id and course_id=v_course_id;
    end if;
  end if;
  return jsonb_build_object('id',v_attempt.id,'attempt_no',v_attempt.attempt_no,
    'status',v_attempt.status,'score',v_attempt.score,'passed',v_attempt.passed,
    'submitted_at',v_attempt.submitted_at);
end;
$$;
revoke all on function public.commit_learning_assessment_submission(uuid,uuid,jsonb,numeric,boolean,uuid,uuid) from public,anon,authenticated;
grant execute on function public.commit_learning_assessment_submission(uuid,uuid,jsonb,numeric,boolean,uuid,uuid) to service_role;