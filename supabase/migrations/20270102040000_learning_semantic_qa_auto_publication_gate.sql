create or replace function public.learning_auto_publish_validated_course(
  p_course_id uuid,
  p_semantic_run_id uuid
) returns boolean
language plpgsql
security definer
set search_path = pg_catalog, public, private
as $function$
declare
  v_course public.learning_courses%rowtype;
  v_semantic private.learning_semantic_qa_runs%rowtype;
  v_latest_qa uuid;
begin
  if auth.role() <> 'service_role' then
    raise insufficient_privilege using message = 'service_role_required';
  end if;

  select * into v_course
  from public.learning_courses
  where id = p_course_id
  for update;
  if not found then raise exception 'course_not_found'; end if;
  if v_course.status <> 'draft' then raise exception 'course_must_be_draft'; end if;

  select * into v_semantic
  from private.learning_semantic_qa_runs
  where id = p_semantic_run_id and course_id = p_course_id
  for update;
  if not found then raise exception 'semantic_run_not_found'; end if;
  if v_semantic.run_status <> 'completed'
     or v_semantic.human_confirmation_status <> 'not_required'
     or v_semantic.blocker_count <> 0
     or v_semantic.warning_count <> 0
     or v_semantic.output_summary->>'all_lessons_approved' <> 'true' then
    raise exception 'semantic_qa_publication_gate_not_passed';
  end if;

  if exists (
    select 1
    from public.learning_lessons l
    left join private.learning_qa_runs r on r.id = l.automated_check_run_id
    where l.course_id = p_course_id
      and (
        l.status <> 'draft'
        or l.regulatory_review_status <> 'approved'
        or l.automated_check_status <> 'passed'
        or l.automated_check_run_id is null
        or r.id is null
        or r.run_status <> 'passed'
        or r.completed_at is null
        or r.completed_at < l.updated_at
        or r.completed_at < v_course.updated_at
        or not ((v_semantic.output_summary->'lesson_versions') @> jsonb_build_array(
          jsonb_build_object('lesson_id', l.id, 'version', l.version)
        ))
      )
  ) then
    raise exception 'lesson_semantic_or_deterministic_readiness_not_current';
  end if;

  if not exists (select 1 from public.learning_lessons where course_id = p_course_id) then
    raise exception 'course_has_no_lessons';
  end if;

  if exists (
    select 1 from public.learning_lessons l
    where l.course_id = p_course_id
      and (
        not exists (select 1 from public.learning_assessments a where a.lesson_id = l.id)
        or exists (
          select 1 from public.learning_assessments a
          where a.lesson_id = l.id and (
            not exists (select 1 from public.learning_questions q where q.assessment_id = a.id)
            or exists (
              select 1 from public.learning_questions q
              where q.assessment_id = a.id
                and not exists (select 1 from private.learning_question_keys k where k.question_id = q.id)
            )
          )
        )
      )
  ) then
    raise exception 'assessments_questions_and_private_answer_keys_required';
  end if;

  update public.learning_questions q
  set status = 'published'
  from public.learning_assessments a
  join public.learning_lessons l on l.id = a.lesson_id
  where q.assessment_id = a.id and l.course_id = p_course_id and q.status <> 'published';

  update public.learning_assessments a
  set status = 'published'
  from public.learning_lessons l
  where a.lesson_id = l.id and l.course_id = p_course_id and a.status <> 'published';

  update public.learning_lessons
  set status = 'published', published_at = coalesce(published_at, now())
  where course_id = p_course_id and status <> 'published';

  update public.learning_courses
  set status = 'published', published_at = coalesce(published_at, now())
  where id = p_course_id and status <> 'published';

  select id into v_latest_qa
  from private.learning_qa_runs
  where course_id = p_course_id and run_status = 'passed'
  order by completed_at desc nulls last, created_at desc
  limit 1;

  if v_latest_qa is null then raise exception 'fresh_deterministic_qa_run_required'; end if;
  return true;
end;
$function$;

revoke all on function public.learning_auto_publish_validated_course(uuid,uuid) from public, anon, authenticated;
grant execute on function public.learning_auto_publish_validated_course(uuid,uuid) to service_role;
