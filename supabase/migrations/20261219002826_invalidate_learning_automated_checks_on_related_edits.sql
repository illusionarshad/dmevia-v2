create or replace function public.learning_invalidate_automated_check_on_related_content_change()
returns trigger
language plpgsql
security definer
set search_path to 'pg_catalog','public'
as $function$
declare
  v_lesson_id uuid;
begin
  if tg_table_name='learning_lesson_sources' then
    if tg_op in ('UPDATE','DELETE') then
      update public.learning_lessons set automated_check_status='not_run',automated_check_run_id=null,automated_checked_at=null,automated_check_summary='{}'::jsonb where id=old.lesson_id;
    end if;
    if tg_op in ('INSERT','UPDATE') then
      update public.learning_lessons set automated_check_status='not_run',automated_check_run_id=null,automated_checked_at=null,automated_check_summary='{}'::jsonb where id=new.lesson_id;
    end if;
  elsif tg_table_name='learning_assessments' then
    if tg_op in ('UPDATE','DELETE') then
      update public.learning_lessons set automated_check_status='not_run',automated_check_run_id=null,automated_checked_at=null,automated_check_summary='{}'::jsonb where id=old.lesson_id;
    end if;
    if tg_op in ('INSERT','UPDATE') then
      update public.learning_lessons set automated_check_status='not_run',automated_check_run_id=null,automated_checked_at=null,automated_check_summary='{}'::jsonb where id=new.lesson_id;
    end if;
  elsif tg_table_name='learning_questions' then
    if tg_op in ('UPDATE','DELETE') then
      select lesson_id into v_lesson_id from public.learning_assessments where id=old.assessment_id;
      if v_lesson_id is not null then
        update public.learning_lessons set automated_check_status='not_run',automated_check_run_id=null,automated_checked_at=null,automated_check_summary='{}'::jsonb where id=v_lesson_id;
      end if;
    end if;
    if tg_op in ('INSERT','UPDATE') then
      select lesson_id into v_lesson_id from public.learning_assessments where id=new.assessment_id;
      if v_lesson_id is not null then
        update public.learning_lessons set automated_check_status='not_run',automated_check_run_id=null,automated_checked_at=null,automated_check_summary='{}'::jsonb where id=v_lesson_id;
      end if;
    end if;
  end if;
  return null;
end;
$function$;
