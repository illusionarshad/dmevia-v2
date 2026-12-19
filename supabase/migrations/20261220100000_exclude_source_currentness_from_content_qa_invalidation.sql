-- Source-currentness refreshes are metadata-only. They must not invalidate
-- lesson-content QA or force a published lesson into an impossible not_run state.
create or replace function private.learning_invalidate_automated_check_on_related_content_change()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, public, private
as $function$
declare
  v_lesson_id uuid;
  v_question_id uuid;
  v_assessment_id uuid;
begin
  if tg_op='UPDATE' and
     (to_jsonb(new)-'status'-'created_at'-'updated_at'-'last_checked_at'-'is_current')
       is not distinct from
     (to_jsonb(old)-'status'-'created_at'-'updated_at'-'last_checked_at'-'is_current') then
    return null;
  end if;

  if tg_table_name='learning_lesson_sources' then
    if tg_op in ('UPDATE','DELETE') then
      update public.learning_lessons
      set automated_check_status='not_run',automated_check_run_id=null,
          automated_checked_at=null,automated_check_summary='{}'::jsonb
      where id=old.lesson_id;
    end if;
    if tg_op in ('INSERT','UPDATE') then
      update public.learning_lessons
      set automated_check_status='not_run',automated_check_run_id=null,
          automated_checked_at=null,automated_check_summary='{}'::jsonb
      where id=new.lesson_id;
    end if;
  elsif tg_table_name='learning_assessments' then
    if tg_op in ('UPDATE','DELETE') then
      update public.learning_lessons
      set automated_check_status='not_run',automated_check_run_id=null,
          automated_checked_at=null,automated_check_summary='{}'::jsonb
      where id=old.lesson_id;
    end if;
    if tg_op in ('INSERT','UPDATE') then
      update public.learning_lessons
      set automated_check_status='not_run',automated_check_run_id=null,
          automated_checked_at=null,automated_check_summary='{}'::jsonb
      where id=new.lesson_id;
    end if;
  elsif tg_table_name='learning_questions' then
    if tg_op in ('UPDATE','DELETE') then
      select lesson_id into v_lesson_id from public.learning_assessments where id=old.assessment_id;
      if v_lesson_id is not null then
        update public.learning_lessons
        set automated_check_status='not_run',automated_check_run_id=null,
            automated_checked_at=null,automated_check_summary='{}'::jsonb
        where id=v_lesson_id;
      end if;
    end if;
    if tg_op in ('INSERT','UPDATE') then
      select lesson_id into v_lesson_id from public.learning_assessments where id=new.assessment_id;
      if v_lesson_id is not null then
        update public.learning_lessons
        set automated_check_status='not_run',automated_check_run_id=null,
            automated_checked_at=null,automated_check_summary='{}'::jsonb
        where id=v_lesson_id;
      end if;
    end if;
  elsif tg_table_name='learning_question_keys' then
    if tg_op in ('UPDATE','DELETE') then v_question_id:=old.question_id; end if;
    if tg_op in ('INSERT','UPDATE') then v_question_id:=new.question_id; end if;
    select a.lesson_id into v_lesson_id
    from public.learning_questions q
    join public.learning_assessments a on a.id=q.assessment_id
    where q.id=v_question_id;
    if v_lesson_id is not null then
      update public.learning_lessons
      set automated_check_status='not_run',automated_check_run_id=null,
          automated_checked_at=null,automated_check_summary='{}'::jsonb
      where id=v_lesson_id;
    end if;
  end if;
  return null;
end;
$function$;