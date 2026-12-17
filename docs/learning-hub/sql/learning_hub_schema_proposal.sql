-- DMEvia Learning Hub — schema proposal (NOT APPLIED)
-- Target: dmevia-production / PostgreSQL 17
-- Review date: 2026-12-18
-- This is a reviewed design artifact. Do not run in production until approved.
-- Security model:
--   * authenticated users read published catalog content only
--   * administrators (public.dmevia_admins) manage course content
--   * learners read only their own enrollments, attempts, responses, progress
--   * Edge Functions using service_role create attempts/responses/progress and read answer keys
--   * answer keys live in non-exposed private schema and are never granted to client roles

begin;

create schema if not exists private;
revoke all on schema private from public, anon, authenticated;
grant usage on schema private to service_role;

create table if not exists public.learning_courses (
  id uuid primary key default gen_random_uuid(),
  course_code text not null unique,
  slug text not null unique,
  title text not null,
  description text,
  level text not null default 'intermediate'
    check (level in ('beginner','intermediate','advanced','mixed')),
  estimated_minutes integer check (estimated_minutes is null or estimated_minutes > 0),
  status text not null default 'draft'
    check (status in ('draft','in_review','published','archived')),
  version integer not null default 1 check (version > 0),
  jurisdiction text not null default 'US - Original Medicare Part B DMEPOS',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  published_at timestamptz,
  created_by uuid references auth.users(id) on delete set null,
  updated_by uuid references auth.users(id) on delete set null
);

create table if not exists public.learning_lessons (
  id uuid primary key default gen_random_uuid(),
  course_id uuid not null references public.learning_courses(id) on delete cascade,
  lesson_code text not null unique,
  slug text not null,
  title text not null,
  summary text,
  sequence_no integer not null check (sequence_no > 0),
  estimated_minutes integer check (estimated_minutes is null or estimated_minutes > 0),
  content_markdown text not null default '',
  status text not null default 'draft'
    check (status in ('draft','in_review','published','archived')),
  version integer not null default 1 check (version > 0),
  jurisdiction text not null default 'US - Original Medicare Part B DMEPOS',
  regulatory_verified_at timestamptz,
  regulatory_review_status text not null default 'not_reviewed'
    check (regulatory_review_status in ('not_reviewed','source_checked','needs_correction','pending_human_review','approved','expired')),
  human_approved_at timestamptz,
  human_approved_by uuid references auth.users(id) on delete set null,
  next_review_due date,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  published_at timestamptz,
  created_by uuid references auth.users(id) on delete set null,
  updated_by uuid references auth.users(id) on delete set null,
  unique(course_id, slug),
  unique(course_id, sequence_no),
  check (status <> 'published' or (regulatory_review_status = 'approved' and human_approved_at is not null))
);

create table if not exists public.learning_lesson_sources (
  id uuid primary key default gen_random_uuid(),
  lesson_id uuid not null references public.learning_lessons(id) on delete cascade,
  source_name text not null,
  source_url text not null,
  source_type text not null default 'official_guidance'
    check (source_type in ('statute','regulation','manual','lcd','policy_article','official_guidance','mac_guidance','other')),
  jurisdiction text not null default 'US - Medicare',
  source_version text,
  published_or_effective_date date,
  last_checked_at timestamptz not null,
  verification_notes text,
  is_current boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.learning_assessments (
  id uuid primary key default gen_random_uuid(),
  lesson_id uuid not null unique references public.learning_lessons(id) on delete cascade,
  title text not null,
  passing_score numeric(5,2) not null default 80 check (passing_score between 0 and 100),
  max_attempts integer check (max_attempts is null or max_attempts > 0),
  is_required boolean not null default true,
  status text not null default 'draft'
    check (status in ('draft','published','archived')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.learning_questions (
  id uuid primary key default gen_random_uuid(),
  assessment_id uuid not null references public.learning_assessments(id) on delete cascade,
  question_code text not null unique,
  sequence_no integer not null check (sequence_no > 0),
  question_text text not null,
  question_type text not null default 'single_choice'
    check (question_type in ('single_choice','multiple_choice','true_false')),
  options jsonb not null,
  points numeric(7,2) not null default 1 check (points > 0),
  explanation_after_submit text,
  status text not null default 'draft'
    check (status in ('draft','published','archived')),
  created_at timestamptz not null default now(),
  unique(assessment_id, sequence_no),
  check (jsonb_typeof(options) = 'array' and jsonb_array_length(options) >= 2)
);

-- Correct answers are intentionally isolated from all client-readable schemas.
create table if not exists private.learning_question_keys (
  question_id uuid primary key references public.learning_questions(id) on delete cascade,
  correct_option_keys jsonb not null,
  rationale text,
  updated_at timestamptz not null default now(),
  check (jsonb_typeof(correct_option_keys) = 'array' and jsonb_array_length(correct_option_keys) >= 1)
);
revoke all on private.learning_question_keys from public, anon, authenticated;
grant select, insert, update, delete on private.learning_question_keys to service_role;

create table if not exists public.learning_enrollments (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  course_id uuid not null references public.learning_courses(id) on delete restrict,
  enrollment_status text not null default 'active'
    check (enrollment_status in ('active','completed','suspended','cancelled')),
  enrolled_at timestamptz not null default now(),
  completed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(user_id, course_id)
);

create table if not exists public.learning_assessment_attempts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  assessment_id uuid not null references public.learning_assessments(id) on delete restrict,
  attempt_no integer not null check (attempt_no > 0),
  status text not null default 'in_progress'
    check (status in ('in_progress','submitted','scored','voided')),
  score numeric(5,2) check (score is null or score between 0 and 100),
  passed boolean,
  started_at timestamptz not null default now(),
  submitted_at timestamptz,
  scored_at timestamptz,
  scoring_version text,
  unique(user_id, assessment_id, attempt_no)
);

create table if not exists public.learning_assessment_responses (
  id uuid primary key default gen_random_uuid(),
  attempt_id uuid not null references public.learning_assessment_attempts(id) on delete cascade,
  question_id uuid not null references public.learning_questions(id) on delete restrict,
  selected_option_keys jsonb not null,
  answered_at timestamptz not null default now(),
  unique(attempt_id, question_id),
  check (jsonb_typeof(selected_option_keys) = 'array')
);

create table if not exists public.learning_progress (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  lesson_id uuid not null references public.learning_lessons(id) on delete cascade,
  progress_status text not null default 'not_started'
    check (progress_status in ('not_started','in_progress','completed')),
  percent_complete numeric(5,2) not null default 0
    check (percent_complete between 0 and 100),
  first_started_at timestamptz,
  last_accessed_at timestamptz,
  completed_at timestamptz,
  last_assessment_attempt_id uuid references public.learning_assessment_attempts(id) on delete set null,
  updated_at timestamptz not null default now(),
  unique(user_id, lesson_id),
  check (
    (progress_status = 'completed' and percent_complete = 100 and completed_at is not null)
    or progress_status <> 'completed'
  )
);

create index if not exists learning_lessons_course_sequence_idx
  on public.learning_lessons(course_id, sequence_no);
create index if not exists learning_sources_lesson_current_idx
  on public.learning_lesson_sources(lesson_id, is_current);
create index if not exists learning_questions_assessment_sequence_idx
  on public.learning_questions(assessment_id, sequence_no);
create index if not exists learning_enrollments_user_status_idx
  on public.learning_enrollments(user_id, enrollment_status);
create index if not exists learning_attempts_user_assessment_idx
  on public.learning_assessment_attempts(user_id, assessment_id, started_at desc);
create index if not exists learning_progress_user_status_idx
  on public.learning_progress(user_id, progress_status);

-- Enable RLS on every exposed public table.
alter table public.learning_courses enable row level security;
alter table public.learning_lessons enable row level security;
alter table public.learning_lesson_sources enable row level security;
alter table public.learning_assessments enable row level security;
alter table public.learning_questions enable row level security;
alter table public.learning_enrollments enable row level security;
alter table public.learning_assessment_attempts enable row level security;
alter table public.learning_assessment_responses enable row level security;
alter table public.learning_progress enable row level security;
alter table private.learning_question_keys enable row level security;

-- Learner catalog reads: published material only.
create policy learning_courses_read_published on public.learning_courses
  for select to authenticated using (status = 'published');
create policy learning_lessons_read_published on public.learning_lessons
  for select to authenticated using (
    status = 'published'
    and exists (select 1 from public.learning_courses c where c.id = course_id and c.status = 'published')
  );
create policy learning_sources_read_published on public.learning_lesson_sources
  for select to authenticated using (
    exists (select 1 from public.learning_lessons l where l.id = lesson_id and l.status = 'published')
  );
create policy learning_assessments_read_published on public.learning_assessments
  for select to authenticated using (
    status = 'published'
    and exists (select 1 from public.learning_lessons l where l.id = lesson_id and l.status = 'published')
  );
create policy learning_questions_read_published on public.learning_questions
  for select to authenticated using (
    status = 'published'
    and exists (
      select 1 from public.learning_assessments a
      join public.learning_lessons l on l.id = a.lesson_id
      where a.id = assessment_id and a.status = 'published' and l.status = 'published'
    )
  );

-- Content management: admin identity comes from the existing, RLS-protected admin registry.
create policy learning_courses_admin_all on public.learning_courses
  for all to authenticated
  using (exists (select 1 from public.dmevia_admins da where da.user_id = (select auth.uid())))
  with check (exists (select 1 from public.dmevia_admins da where da.user_id = (select auth.uid())));
create policy learning_lessons_admin_all on public.learning_lessons
  for all to authenticated
  using (exists (select 1 from public.dmevia_admins da where da.user_id = (select auth.uid())))
  with check (exists (select 1 from public.dmevia_admins da where da.user_id = (select auth.uid())));
create policy learning_sources_admin_all on public.learning_lesson_sources
  for all to authenticated
  using (exists (select 1 from public.dmevia_admins da where da.user_id = (select auth.uid())))
  with check (exists (select 1 from public.dmevia_admins da where da.user_id = (select auth.uid())));
create policy learning_assessments_admin_all on public.learning_assessments
  for all to authenticated
  using (exists (select 1 from public.dmevia_admins da where da.user_id = (select auth.uid())))
  with check (exists (select 1 from public.dmevia_admins da where da.user_id = (select auth.uid())));
create policy learning_questions_admin_all on public.learning_questions
  for all to authenticated
  using (exists (select 1 from public.dmevia_admins da where da.user_id = (select auth.uid())))
  with check (exists (select 1 from public.dmevia_admins da where da.user_id = (select auth.uid())));

-- Learners can see only their own learning records. Mutations are performed by trusted server functions.
create policy learning_enrollments_read_own on public.learning_enrollments
  for select to authenticated using (user_id = (select auth.uid()));
create policy learning_attempts_read_own on public.learning_assessment_attempts
  for select to authenticated using (user_id = (select auth.uid()));
create policy learning_responses_read_own on public.learning_assessment_responses
  for select to authenticated using (
    exists (select 1 from public.learning_assessment_attempts a
      where a.id = attempt_id and a.user_id = (select auth.uid()))
  );
create policy learning_progress_read_own on public.learning_progress
  for select to authenticated using (user_id = (select auth.uid()));

-- Minimal client grants. Data API exposure and RLS are separate controls.
grant select on public.learning_courses, public.learning_lessons,
  public.learning_lesson_sources, public.learning_assessments,
  public.learning_questions, public.learning_enrollments,
  public.learning_assessment_attempts, public.learning_assessment_responses,
  public.learning_progress to authenticated;

-- Admin writes are authorized by RLS. Learner writes are server-mediated.
grant insert, update, delete on public.learning_courses, public.learning_lessons,
  public.learning_lesson_sources, public.learning_assessments,
  public.learning_questions to authenticated;
grant select, insert, update, delete on public.learning_courses, public.learning_lessons,
  public.learning_lesson_sources, public.learning_assessments,
  public.learning_questions, public.learning_enrollments,
  public.learning_assessment_attempts, public.learning_assessment_responses,
  public.learning_progress to service_role;

commit;

-- Follow-up verification after a migration is applied:
-- 1) list_tables(... verbose=true) and confirm all tables/columns/FKs.
-- 2) query pg_policies and ensure RLS enabled on every public table.
-- 3) test as anon: no access; authenticated learner: published catalog and own records only.
-- 4) test as a non-admin: cannot insert/update/delete catalog content.
-- 5) test as admin: can manage catalog.
-- 6) verify answer keys are inaccessible to anon/authenticated and readable only by service_role.
-- 7) run Supabase security/performance advisors.
