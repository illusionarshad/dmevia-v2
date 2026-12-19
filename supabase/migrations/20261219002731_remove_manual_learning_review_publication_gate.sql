create or replace function public.learning_guard_versioned_content_changes()
returns trigger
language plpgsql
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_content_changed boolean := false;
begin
  if tg_table_name='learning_lessons' then
    v_content_changed := row(new.course_id,new.lesson_code,new.slug,new.title,new.summary,
      new.sequence_no,new.estimated_minutes,new.content_markdown,new.jurisdiction)
      is distinct from row(old.course_id,old.lesson_code,old.slug,old.title,old.summary,
      old.sequence_no,old.estimated_minutes,old.content_markdown,old.jurisdiction);
    if v_content_changed then
      if old.status='published' then raise exception 'unpublish_lesson_before_editing_or_moving_published_lesson'; end if;
      if new.version <> old.version + 1 then raise exception 'lesson_content_change_requires_version_increment'; end if;
      new.human_approved_at:=null;
      new.human_approved_by:=null;
      new.regulatory_review_status:='needs_correction';
      new.regulatory_verified_at:=null;
      new.next_review_due:=null;
      new.automated_check_status:='not_run';
      new.automated_check_run_id:=null;
      new.automated_checked_at:=null;
      new.automated_check_summary:='{}'::jsonb;
    end if;
  elsif tg_table_name='learning_courses' then
    v_content_changed := row(new.course_code,new.slug,new.title,new.description,new.level,
      new.estimated_minutes,new.jurisdiction)
      is distinct from row(old.course_code,old.slug,old.title,old.description,old.level,
      old.estimated_minutes,old.jurisdiction);
    if v_content_changed then
      if old.status='published' then raise exception 'unpublish_course_before_editing_published_course'; end if;
      if new.version <> old.version + 1 then raise exception 'course_content_change_requires_version_increment'; end if;
    end if;
  end if;
  return new;
end;
$function$;

create or replace function public.learning_enforce_publication_readiness()
returns trigger
language plpgsql
security definer
set search_path to 'pg_catalog', 'public', 'private'
as $function$
declare
  v_course_id uuid;
  v_lesson_id uuid;
begin
  if tg_table_name='learning_courses' then
    v_course_id:=new.id;
  elsif tg_table_name='learning_lessons' then
    v_course_id:=new.course_id;
    v_lesson_id:=new.id;
  elsif tg_table_name='learning_assessments' then
    v_lesson_id:=new.lesson_id;
    select course_id into v_course_id from public.learning_lessons where id=new.lesson_id;
  elsif tg_table_name='learning_questions' then
    select a.lesson_id,l.course_id into v_lesson_id,v_course_id
    from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id
    where a.id=new.assessment_id;
  end if;

  if new.status is distinct from 'published' then return new; end if;
  if tg_op='UPDATE' and old.status='published' then return new; end if;
  if v_course_id is null then raise exception 'publication_course_not_found'; end if;

  if exists (
    select 1
    from public.learning_lessons l
    left join private.learning_qa_runs r on r.id=l.automated_check_run_id
    join public.learning_courses c on c.id=l.course_id
    where l.course_id=v_course_id and (
      l.automated_check_status<>'passed' or l.automated_check_run_id is null
      or l.automated_checked_at is null or r.id is null or r.run_status<>'passed'
      or r.completed_at is null or r.completed_at<l.updated_at or r.completed_at<c.updated_at
    )
  ) then raise exception 'fresh_automated_course_validation_required'; end if;

  if tg_table_name='learning_lessons' then
    if new.automated_check_status<>'passed' or new.automated_check_run_id is null then
      raise exception 'automated_lesson_validation_required_before_publication';
    end if;
    if not exists (
      select 1 from private.learning_qa_runs r
      where r.id=new.automated_check_run_id and r.course_id=new.course_id
        and r.run_status='passed' and r.completed_at>=new.updated_at
    ) then raise exception 'fresh_successful_automated_lesson_validation_required'; end if;
    if not exists (select 1 from public.learning_assessments a where a.lesson_id=new.id and a.status='published') then
      raise exception 'published_assessment_required_before_lesson_publication';
    end if;
    if exists (
      select 1 from public.learning_assessments a where a.lesson_id=new.id and (
        not exists (select 1 from public.learning_questions q where q.assessment_id=a.id)
        or exists (select 1 from public.learning_questions q where q.assessment_id=a.id and q.status<>'published')
      )
    ) then raise exception 'all_assessment_questions_must_be_published_before_lesson'; end if;

  elsif tg_table_name='learning_questions' then
    if not exists (select 1 from public.learning_question_keys k where k.question_id=new.id) then
      raise exception 'private_answer_key_required_before_question_publication';
    end if;
    if not exists (
      select 1 from public.learning_lessons l
      join private.learning_qa_runs r on r.id=l.automated_check_run_id
      where l.id=v_lesson_id and l.automated_check_status='passed'
        and r.run_status='passed' and r.completed_at>=l.updated_at
    ) then raise exception 'automated_lesson_validation_required_before_question_publication'; end if;

  elsif tg_table_name='learning_assessments' then
    if not exists (
      select 1 from public.learning_lessons l
      join private.learning_qa_runs r on r.id=l.automated_check_run_id
      where l.id=new.lesson_id and l.automated_check_status='passed'
        and r.run_status='passed' and r.completed_at>=l.updated_at
    ) then raise exception 'automated_lesson_validation_required_before_assessment_publication'; end if;
    if not exists (select 1 from public.learning_questions q where q.assessment_id=new.id)
      or exists (
        select 1 from public.learning_questions q where q.assessment_id=new.id and (
          q.status<>'published' or not exists (select 1 from public.learning_question_keys k where k.question_id=q.id)
        )
      ) then raise exception 'all_questions_and_answer_keys_must_be_ready_before_assessment_publication'; end if;

  elsif tg_table_name='learning_courses' then
    if exists (
      select 1 from public.learning_lessons l where l.course_id=new.id and (
        l.status<>'published' or l.automated_check_status<>'passed' or l.automated_check_run_id is null
      )
    ) then raise exception 'all_lessons_must_pass_automated_validation_and_be_published_before_course_publication'; end if;
    if exists (
      select 1 from public.learning_lessons l left join public.learning_assessments a on a.lesson_id=l.id
      where l.course_id=new.id and (a.id is null or a.status<>'published')
    ) then raise exception 'all_lesson_assessments_must_be_published_before_course_publication'; end if;
    if exists (
      select 1 from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id
      where l.course_id=new.id and (
        not exists (select 1 from public.learning_questions q where q.assessment_id=a.id)
        or exists (select 1 from public.learning_questions q where q.assessment_id=a.id and (
          q.status<>'published' or not exists (select 1 from public.learning_question_keys k where k.question_id=q.id)
        ))
      )
    ) then raise exception 'all_assessment_questions_and_answer_keys_must_be_published_before_course'; end if;
  end if;
  return new;
end;
$function$;

create or replace function public.learning_qa_persist_run(p_run jsonb, p_findings jsonb)
returns uuid
language plpgsql
set search_path to 'pg_catalog', 'private', 'public'
as $function$
declare
  v_run_id uuid;
  v_finding jsonb;
begin
  if jsonb_typeof(p_run) <> 'object' then raise exception 'run_payload_must_be_object'; end if;
  if jsonb_typeof(coalesce(p_findings,'[]'::jsonb)) <> 'array' then raise exception 'findings_payload_must_be_array'; end if;

  insert into private.learning_qa_runs (
    course_id,run_status,qa_engine,qa_engine_version,ruleset_version,
    model_provider,model_name,model_version,initiated_by,started_at,completed_at,
    lesson_count,finding_count,blocker_count,warning_count,info_count,
    source_check_summary,input_snapshot,output_summary,error_code,error_message
  ) values (
    (p_run->>'course_id')::uuid,p_run->>'run_status',p_run->>'qa_engine',
    p_run->>'qa_engine_version',p_run->>'ruleset_version',p_run->>'model_provider',
    p_run->>'model_name',p_run->>'model_version',nullif(p_run->>'initiated_by','')::uuid,
    nullif(p_run->>'started_at','')::timestamptz,nullif(p_run->>'completed_at','')::timestamptz,
    coalesce((p_run->>'lesson_count')::integer,0),coalesce((p_run->>'finding_count')::integer,0),
    coalesce((p_run->>'blocker_count')::integer,0),coalesce((p_run->>'warning_count')::integer,0),
    coalesce((p_run->>'info_count')::integer,0),coalesce(p_run->'source_check_summary','{}'::jsonb),
    coalesce(p_run->'input_snapshot','{}'::jsonb),coalesce(p_run->'output_summary','{}'::jsonb),
    p_run->>'error_code',p_run->>'error_message'
  ) returning id into v_run_id;

  for v_finding in select value from jsonb_array_elements(coalesce(p_findings,'[]'::jsonb))
  loop
    insert into private.learning_qa_findings (
      run_id,course_id,lesson_id,finding_code,category,severity,finding_status,
      title,description,evidence,source_references,recommended_action,confidence
    ) values (
      v_run_id,(v_finding->>'course_id')::uuid,nullif(v_finding->>'lesson_id','')::uuid,
      v_finding->>'finding_code',v_finding->>'category',v_finding->>'severity',
      coalesce(v_finding->>'finding_status','open'),v_finding->>'title',
      v_finding->>'description',coalesce(v_finding->'evidence','[]'::jsonb),
      coalesce(v_finding->'source_references','[]'::jsonb),v_finding->>'recommended_action',
      nullif(v_finding->>'confidence','')::numeric
    );
  end loop;

  update public.learning_lessons l
  set automated_check_status=case when exists (
        select 1 from jsonb_array_elements(coalesce(p_findings,'[]'::jsonb)) f
        where f->>'lesson_id'=l.id::text and f->>'severity' in ('blocker','warning')
      ) then 'issues_found' else 'passed' end,
      automated_check_run_id=v_run_id,
      automated_checked_at=coalesce(nullif(p_run->>'completed_at','')::timestamptz,now()),
      automated_check_summary=jsonb_build_object(
        'ruleset_version',p_run->>'ruleset_version',
        'qa_engine_version',p_run->>'qa_engine_version',
        'blockers',(select count(*) from jsonb_array_elements(coalesce(p_findings,'[]'::jsonb)) f where f->>'lesson_id'=l.id::text and f->>'severity'='blocker'),
        'warnings',(select count(*) from jsonb_array_elements(coalesce(p_findings,'[]'::jsonb)) f where f->>'lesson_id'=l.id::text and f->>'severity'='warning'),
        'info',(select count(*) from jsonb_array_elements(coalesce(p_findings,'[]'::jsonb)) f where f->>'lesson_id'=l.id::text and f->>'severity'='info'),
        'validation_scope','deterministic_structure_metadata_source_reachability_and_assessment_integrity'
      )
  where l.course_id=(p_run->>'course_id')::uuid;
  return v_run_id;
end;
$function$;
