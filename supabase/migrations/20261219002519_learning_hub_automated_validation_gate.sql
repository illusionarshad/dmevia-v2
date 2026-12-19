alter table public.learning_lessons
  add column if not exists automated_check_status text not null default 'not_run',
  add column if not exists automated_check_run_id uuid,
  add column if not exists automated_checked_at timestamptz,
  add column if not exists automated_check_summary jsonb not null default '{}'::jsonb;

alter table public.learning_lessons
  drop constraint if exists learning_lessons_automated_check_status_check;
alter table public.learning_lessons
  add constraint learning_lessons_automated_check_status_check
  check (automated_check_status in ('not_run','issues_found','passed'));

alter table public.learning_lessons
  drop constraint if exists learning_lessons_check;
alter table public.learning_lessons
  add constraint learning_lessons_check
  check (
    status <> 'published'
    or (
      automated_check_status = 'passed'
      and automated_check_run_id is not null
      and automated_checked_at is not null
    )
  );

create index if not exists learning_lessons_automated_check_status_idx
  on public.learning_lessons (automated_check_status, course_id);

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
      ),
      updated_at=now()
  where l.course_id=(p_run->>'course_id')::uuid;
  return v_run_id;
end;
$function$;
