create or replace function private.learning_invalidate_automated_check_on_related_content_change()
returns trigger language plpgsql security definer
set search_path to 'pg_catalog','public','private'
as $function$
declare v_lesson_id uuid;
begin
  if tg_table_name='learning_lesson_sources' then
    if tg_op in ('UPDATE','DELETE') then update public.learning_lessons set automated_check_status='not_run',automated_check_run_id=null,automated_checked_at=null,automated_check_summary='{}'::jsonb where id=old.lesson_id; end if;
    if tg_op in ('INSERT','UPDATE') then update public.learning_lessons set automated_check_status='not_run',automated_check_run_id=null,automated_checked_at=null,automated_check_summary='{}'::jsonb where id=new.lesson_id; end if;
  elsif tg_table_name='learning_assessments' then
    if tg_op in ('UPDATE','DELETE') then update public.learning_lessons set automated_check_status='not_run',automated_check_run_id=null,automated_checked_at=null,automated_check_summary='{}'::jsonb where id=old.lesson_id; end if;
    if tg_op in ('INSERT','UPDATE') then update public.learning_lessons set automated_check_status='not_run',automated_check_run_id=null,automated_checked_at=null,automated_check_summary='{}'::jsonb where id=new.lesson_id; end if;
  elsif tg_table_name='learning_questions' then
    if tg_op in ('UPDATE','DELETE') then
      select lesson_id into v_lesson_id from public.learning_assessments where id=old.assessment_id;
      if v_lesson_id is not null then update public.learning_lessons set automated_check_status='not_run',automated_check_run_id=null,automated_checked_at=null,automated_check_summary='{}'::jsonb where id=v_lesson_id; end if;
    end if;
    if tg_op in ('INSERT','UPDATE') then
      select lesson_id into v_lesson_id from public.learning_assessments where id=new.assessment_id;
      if v_lesson_id is not null then update public.learning_lessons set automated_check_status='not_run',automated_check_run_id=null,automated_checked_at=null,automated_check_summary='{}'::jsonb where id=v_lesson_id; end if;
    end if;
  end if;
  return null;
end;
$function$;
revoke all on function private.learning_invalidate_automated_check_on_related_content_change() from public,anon;
grant execute on function private.learning_invalidate_automated_check_on_related_content_change() to authenticated,service_role;
drop trigger if exists learning_sources_invalidate_automated_check on public.learning_lesson_sources;
create trigger learning_sources_invalidate_automated_check after insert or update or delete on public.learning_lesson_sources for each row execute function private.learning_invalidate_automated_check_on_related_content_change();
drop trigger if exists learning_assessments_invalidate_automated_check on public.learning_assessments;
create trigger learning_assessments_invalidate_automated_check after insert or update or delete on public.learning_assessments for each row execute function private.learning_invalidate_automated_check_on_related_content_change();
drop trigger if exists learning_questions_invalidate_automated_check on public.learning_questions;
create trigger learning_questions_invalidate_automated_check after insert or update or delete on public.learning_questions for each row execute function private.learning_invalidate_automated_check_on_related_content_change();
drop function if exists public.learning_invalidate_automated_check_on_related_content_change();
