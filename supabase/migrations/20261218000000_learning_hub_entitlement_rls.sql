-- Gate all published Learning Hub content behind a verified LIVE DMEvia subscription.
-- Admins retain access for editorial review. Sandbox subscriptions never qualify.
-- Apply only after reviewing this migration against production policies.

create or replace function public.has_active_learning_entitlement()
returns boolean
language sql
stable
security definer
set search_path = pg_catalog, public
as $$
  select exists (
    select 1
    from public.subscriptions s
    where s.user_id = auth.uid()
      and s.paddle_environment = 'live'
      and s.plan_name in ('Basic', 'Professional', 'Enterprise')
      and s.subscription_status in ('active', 'trialing')
      and s.current_period_end > now()
  );
$$;

revoke all on function public.has_active_learning_entitlement() from public;
revoke all on function public.has_active_learning_entitlement() from anon;
grant execute on function public.has_active_learning_entitlement() to authenticated;

drop policy if exists learning_courses_read_published_or_admin on public.learning_courses;
create policy learning_courses_read_entitled_or_admin
on public.learning_courses
for select to authenticated
using (
  (status = 'published' and public.has_active_learning_entitlement())
  or exists (select 1 from public.dmevia_admins da where da.user_id = auth.uid())
);

drop policy if exists learning_lessons_read_published_or_admin on public.learning_lessons;
create policy learning_lessons_read_entitled_or_admin
on public.learning_lessons
for select to authenticated
using (
  (
    status = 'published'
    and exists (
      select 1 from public.learning_courses c
      where c.id = learning_lessons.course_id
        and c.status = 'published'
    )
    and public.has_active_learning_entitlement()
  )
  or exists (select 1 from public.dmevia_admins da where da.user_id = auth.uid())
);

drop policy if exists learning_assessments_read_published_or_admin on public.learning_assessments;
create policy learning_assessments_read_entitled_or_admin
on public.learning_assessments
for select to authenticated
using (
  (
    status = 'published'
    and exists (
      select 1
      from public.learning_lessons l
      join public.learning_courses c on c.id = l.course_id
      where l.id = learning_assessments.lesson_id
        and l.status = 'published'
        and c.status = 'published'
    )
    and public.has_active_learning_entitlement()
  )
  or exists (select 1 from public.dmevia_admins da where da.user_id = auth.uid())
);

drop policy if exists learning_questions_read_published_or_admin on public.learning_questions;
create policy learning_questions_read_entitled_or_admin
on public.learning_questions
for select to authenticated
using (
  (
    status = 'published'
    and exists (
      select 1
      from public.learning_assessments a
      join public.learning_lessons l on l.id = a.lesson_id
      join public.learning_courses c on c.id = l.course_id
      where a.id = learning_questions.assessment_id
        and a.status = 'published'
        and l.status = 'published'
        and c.status = 'published'
    )
    and public.has_active_learning_entitlement()
  )
  or exists (select 1 from public.dmevia_admins da where da.user_id = auth.uid())
);

drop policy if exists learning_sources_read_published_or_admin on public.learning_lesson_sources;
create policy learning_sources_read_entitled_or_admin
on public.learning_lesson_sources
for select to authenticated
using (
  (
    exists (
      select 1
      from public.learning_lessons l
      join public.learning_courses c on c.id = l.course_id
      where l.id = learning_lesson_sources.lesson_id
        and l.status = 'published'
        and c.status = 'published'
    )
    and public.has_active_learning_entitlement()
  )
  or exists (select 1 from public.dmevia_admins da where da.user_id = auth.uid())
);
