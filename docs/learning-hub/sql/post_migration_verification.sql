-- DMEvia Learning Hub post-migration verification queries
-- READ ONLY. Run only after the schema migration and draft seed are applied in a test environment.
-- These checks do not create, update, or delete data.

-- 1) Confirm expected tables and their RLS status.
select n.nspname as schema_name, c.relname as table_name, c.relrowsecurity as rls_enabled
from pg_class c
join pg_namespace n on n.oid=c.relnamespace
where (n.nspname='public' and c.relname in (
  'learning_courses','learning_lessons','learning_lesson_sources',
  'learning_assessments','learning_questions','learning_enrollments',
  'learning_assessment_attempts','learning_assessment_responses','learning_progress'
))
or (n.nspname='private' and c.relname='learning_question_keys')
order by n.nspname,c.relname;

-- 2) Confirm all nine public Learning Hub tables have RLS enabled.
select count(*) as public_learning_tables_with_rls
from pg_class c join pg_namespace n on n.oid=c.relnamespace
where n.nspname='public' and c.relkind='r' and c.relrowsecurity
and c.relname like 'learning_%';
-- Expected: 9

-- 3) Confirm RLS policies are present.
select schemaname,tablename,policyname,roles,cmd
from pg_policies
where (schemaname='public' and tablename like 'learning_%')
order by tablename,policyname;

-- 4) Confirm no anon privileges on Learning Hub public tables.
select table_name,privilege_type
from information_schema.role_table_grants
where table_schema='public' and table_name like 'learning_%' and grantee='anon';
-- Expected: zero rows

-- 5) Confirm the private answer-key table has no browser-role privileges.
select grantee,privilege_type
from information_schema.role_table_grants
where table_schema='private' and table_name='learning_question_keys'
  and grantee in ('anon','authenticated');
-- Expected: zero rows

-- 6) Confirm the Course 3 draft seed shape.
select c.course_code,c.status as course_status,count(distinct l.id) as lesson_count
from public.learning_courses c
left join public.learning_lessons l on l.course_id=c.id
where c.course_code='C3'
group by c.course_code,c.status;
-- Expected after seed: C3 / draft / 6

select l.lesson_code,l.status,l.regulatory_review_status,
       count(distinct a.id) as assessment_count,
       count(distinct q.id) as question_count
from public.learning_lessons l
left join public.learning_assessments a on a.lesson_id=l.id
left join public.learning_questions q on q.assessment_id=a.id
where l.lesson_code like 'C3-L%'
group by l.id,l.lesson_code,l.status,l.regulatory_review_status
order by l.lesson_code;
-- Expected: six rows, all draft/pending_human_review, one assessment and five questions each.

-- 7) Confirm answer keys exist for the draft question set.
select count(*) as answer_key_count
from private.learning_question_keys k
join public.learning_questions q on q.id=k.question_id
where q.question_code like 'C3-L%-Q%';
-- Expected: 30

-- 8) Confirm no lesson has accidentally passed the publication gate.
select lesson_code,status,regulatory_review_status,human_approved_at
from public.learning_lessons
where lesson_code like 'C3-L%' and status='published';
-- Expected: zero rows until explicit human approval.

-- Note: RLS must additionally be tested with real anon, learner, non-admin and admin JWTs.
-- Catalog access, cross-user isolation, answer-key secrecy, subscription entitlements,
-- and Edge Function validation cannot be proven by catalog inspection alone.
