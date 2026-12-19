create or replace function public.learning_admin_workflow_dashboard(p_course_id uuid)
returns jsonb language plpgsql security definer
set search_path to 'pg_catalog','private','public'
as $function$
declare v_course jsonb;v_lessons jsonb;v_runs jsonb;v_findings jsonb;v_sources jsonb;v_semantic_runs jsonb;
begin
  select to_jsonb(c) into v_course from public.learning_courses c where c.id=p_course_id;
  if v_course is null then raise exception 'course_not_found'; end if;
  select coalesce(jsonb_agg(to_jsonb(x) order by x.sequence_no),'[]'::jsonb) into v_lessons from public.learning_lessons x where x.course_id=p_course_id;
  select coalesce(jsonb_agg(to_jsonb(x) order by x.created_at desc),'[]'::jsonb) into v_runs from (select id,run_status,ruleset_version,lesson_count,finding_count,blocker_count,warning_count,source_check_summary,created_at,completed_at from private.learning_qa_runs where course_id=p_course_id order by created_at desc limit 10) x;
  select coalesce(jsonb_agg(to_jsonb(x) order by x.created_at desc),'[]'::jsonb) into v_findings from (select id,run_id,lesson_id,finding_code,severity,finding_status,title,description,evidence,recommended_action,created_at from private.learning_qa_findings where course_id=p_course_id order by created_at desc limit 150) x;
  select coalesce(jsonb_agg(jsonb_build_object('id',s.id,'lesson_id',s.lesson_id,'source_name',s.source_name,'source_url',s.source_url,'source_version',s.source_version,'published_or_effective_date',s.published_or_effective_date,'valid_through',s.valid_through,'last_checked_at',s.last_checked_at,'is_current',s.is_current) order by s.source_name),'[]'::jsonb) into v_sources from public.learning_lesson_sources s join public.learning_lessons l on l.id=s.lesson_id where l.course_id=p_course_id;
  select coalesce(jsonb_agg(to_jsonb(x) order by x.created_at desc),'[]'::jsonb) into v_semantic_runs from (select id,provider,model_name,prompt_version,run_status,lesson_count,finding_count,blocker_count,warning_count,human_confirmation_status,review_scope,reviewer_notes,created_at,completed_at from private.learning_semantic_qa_runs where course_id=p_course_id order by created_at desc limit 10) x;
  return jsonb_build_object('course',v_course,'lessons',v_lessons,'runs',v_runs,'findings',v_findings,'sources',v_sources,'semantic_runs',v_semantic_runs);
end;
$function$;
