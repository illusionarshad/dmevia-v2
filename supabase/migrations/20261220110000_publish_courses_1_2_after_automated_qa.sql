-- Publish reconstructed Courses 1 and 2 only after automated and semantic QA.
-- The checks are fail-closed; this migration does not create approval attestations.
do $$
declare
  v_code text;
  v_course_id uuid;
  v_lesson_count integer;
  v_assessment_count integer;
  v_question_count integer;
  v_missing_keys integer;
  v_qa_ok boolean;
  v_semantic_ok boolean;
begin
  foreach v_code in array array['C1','C2'] loop
    select id into v_course_id from public.learning_courses where course_code=v_code;
    if v_course_id is null then raise exception 'required_course_missing:%',v_code; end if;

    select count(*) into v_lesson_count from public.learning_lessons where course_id=v_course_id;
    select count(*) into v_assessment_count
    from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.course_id=v_course_id;
    select count(*) into v_question_count
    from public.learning_questions q join public.learning_assessments a on a.id=q.assessment_id
    join public.learning_lessons l on l.id=a.lesson_id where l.course_id=v_course_id;
    select count(*) into v_missing_keys
    from public.learning_questions q join public.learning_assessments a on a.id=q.assessment_id
    join public.learning_lessons l on l.id=a.lesson_id
    left join private.learning_question_keys k on k.question_id=q.id
    where l.course_id=v_course_id and k.question_id is null;

    if v_lesson_count<>6 or v_assessment_count<>6 or v_question_count<>30 or v_missing_keys<>0 then
      raise exception 'course_content_integrity_failed:% lessons=% assessments=% questions=% missing_keys=%',
        v_code,v_lesson_count,v_assessment_count,v_question_count,v_missing_keys;
    end if;

    select exists(
      select 1 from private.learning_qa_runs r
      join public.learning_lessons l on l.course_id=r.course_id
      join public.learning_courses c on c.id=r.course_id
      where r.course_id=v_course_id and r.run_status='passed'
        and r.completed_at>=c.updated_at
      group by r.id,r.completed_at
      having count(*)=6 and r.completed_at>=max(l.updated_at)
    ) into v_qa_ok;
    if not coalesce(v_qa_ok,false) then
      raise exception 'fresh_successful_deterministic_qa_required:%',v_code;
    end if;

    select exists(
      select 1 from private.learning_semantic_qa_runs s
      where s.course_id=v_course_id and s.run_status='completed'
        and s.finding_count=0 and s.blocker_count=0 and s.warning_count=0
        and s.human_confirmation_status='not_required'
        and s.review_method='chatgpt_assisted'
    ) into v_semantic_ok;
    if not coalesce(v_semantic_ok,false) then
      raise exception 'completed_ai_semantic_qa_required:%',v_code;
    end if;
  end loop;
end $$;

begin;
update public.learning_questions
set status='published'
where question_code like 'C1-%' or question_code like 'C2-%';

update public.learning_assessments a
set status='published'
from public.learning_lessons l
where l.id=a.lesson_id and (l.lesson_code like 'C1-%' or l.lesson_code like 'C2-%');

update public.learning_lessons
set status='published',
    regulatory_review_status='source_checked',
    regulatory_verified_at=coalesce(regulatory_verified_at,now()),
    next_review_due=coalesce(next_review_due,current_date+90),
    published_at=coalesce(published_at,now())
where lesson_code like 'C1-%' or lesson_code like 'C2-%';

update public.learning_courses
set status='published',published_at=coalesce(published_at,now())
where course_code in ('C1','C2');
commit;
