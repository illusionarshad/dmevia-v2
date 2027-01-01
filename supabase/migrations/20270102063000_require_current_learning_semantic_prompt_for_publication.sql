CREATE OR REPLACE FUNCTION public.learning_auto_publish_validated_course(p_course_id uuid, p_semantic_run_id uuid)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public', 'private'
AS $function$
declare
  v_course public.learning_courses%rowtype;
  v_semantic private.learning_semantic_qa_runs%rowtype;
  v_current_sources jsonb;
  v_latest_lesson_update timestamptz;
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
     or v_semantic.prompt_version <> 'DMEVIA-LEARNING-SEMANTIC-2027-01-02-v1'
     or v_semantic.human_confirmation_status <> 'not_required'
     or v_semantic.blocker_count <> 0
     or v_semantic.warning_count <> 0
     or v_semantic.output_summary->>'all_lessons_approved' <> 'true'
     or v_semantic.output_summary->>'course_version' <> v_course.version::text
     or v_semantic.created_at < v_course.updated_at then
    raise exception 'semantic_qa_publication_gate_not_passed_or_stale';
  end if;

  select max(updated_at) into v_latest_lesson_update
  from public.learning_lessons where course_id = p_course_id;
  if v_semantic.created_at < coalesce(v_latest_lesson_update, v_course.updated_at) then
    raise exception 'semantic_review_older_than_lesson_content';
  end if;

  select coalesce(jsonb_agg(jsonb_build_object(
    'id',s.id,
    'lesson_id',s.lesson_id,
    'source_version',s.source_version,
    'published_or_effective_date',s.published_or_effective_date,
    'valid_through',s.valid_through,
    'last_checked_at',s.last_checked_at,
    'is_current',s.is_current
  ) order by s.lesson_id,s.id),'[]'::jsonb)
  into v_current_sources
  from public.learning_lesson_sources s
  join public.learning_lessons l on l.id=s.lesson_id
  where l.course_id=p_course_id;

  if v_current_sources is distinct from coalesce(v_semantic.output_summary->'source_snapshot','[]'::jsonb) then
    raise exception 'semantic_source_snapshot_stale';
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

  return true;
end;
$function$;