create table if not exists public.learning_certificates (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete restrict,
  course_id uuid not null references public.learning_courses(id) on delete restrict,
  certificate_number text not null unique,
  verification_token uuid not null unique default gen_random_uuid(),
  learner_name text not null,
  course_code text not null,
  course_title text not null,
  issued_at timestamptz not null default now(),
  status text not null default 'issued' check (status in ('issued','void')),
  is_test boolean not null default false,
  created_at timestamptz not null default now(),
  unique(user_id, course_id)
);
create index if not exists learning_certificates_user_issued_idx on public.learning_certificates(user_id, issued_at desc);
alter table public.learning_certificates enable row level security;
revoke all on public.learning_certificates from anon, authenticated;
grant select on public.learning_certificates to authenticated;
drop policy if exists learning_certificates_select_own on public.learning_certificates;
create policy learning_certificates_select_own on public.learning_certificates for select to authenticated using (user_id = (select auth.uid()));
create or replace function public.learning_issue_course_certificate(p_course_id uuid)
returns table (certificate_id uuid,certificate_number text,verification_token uuid,learner_name text,course_code text,course_title text,issued_at timestamptz,is_test boolean)
language plpgsql security definer set search_path = pg_catalog, public, auth as $$
declare
  v_user_id uuid := auth.uid();
  v_course public.learning_courses%rowtype;
  v_enrollment public.learning_enrollments%rowtype;
  v_name text;
  v_total integer;
  v_completed integer;
  v_test boolean := false;
begin
  if v_user_id is null then raise exception 'authentication_required' using errcode='42501'; end if;
  if p_course_id is null then raise exception 'course_id_required' using errcode='22023'; end if;
  select * into v_course from public.learning_courses c where c.id=p_course_id and c.status='published';
  if not found then raise exception 'published_course_not_found' using errcode='P0002'; end if;
  select * into v_enrollment from public.learning_enrollments e where e.user_id=v_user_id and e.course_id=p_course_id and e.enrollment_status='completed' for update;
  if not found then raise exception 'course_not_completed' using errcode='P0001'; end if;
  select count(*) into v_total from public.learning_lessons l where l.course_id=p_course_id and l.status='published';
  select count(*) into v_completed from public.learning_lessons l join public.learning_progress p on p.lesson_id=l.id and p.user_id=v_user_id where l.course_id=p_course_id and l.status='published' and p.progress_status='completed' and p.percent_complete=100 and p.completed_at is not null;
  if v_total=0 or v_completed<>v_total then raise exception 'all_published_lessons_must_be_completed' using errcode='P0001'; end if;
  select nullif(btrim(coalesce(u.raw_user_meta_data->>'full_name',u.raw_user_meta_data->>'name',u.raw_user_meta_data->>'display_name')),'') into v_name from auth.users u where u.id=v_user_id;
  if v_name is null then raise exception 'profile_name_required_for_certificate' using errcode='22023'; end if;
  select exists(select 1 from public.dmevia_admins a where a.user_id=v_user_id) into v_test;
  insert into public.learning_certificates(user_id,course_id,certificate_number,learner_name,course_code,course_title,is_test)
  values(v_user_id,p_course_id,'DMEV-'||to_char(now() at time zone 'UTC','YYYY')||'-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,8)),v_name,v_course.course_code,v_course.title,v_test)
  on conflict(user_id,course_id) do nothing;
  return query select c.id,c.certificate_number,c.verification_token,c.learner_name,c.course_code,c.course_title,c.issued_at,c.is_test from public.learning_certificates c where c.user_id=v_user_id and c.course_id=p_course_id and c.status='issued';
end; $$;
revoke all on function public.learning_issue_course_certificate(uuid) from public,anon;
grant execute on function public.learning_issue_course_certificate(uuid) to authenticated;
create or replace function public.learning_verify_certificate(p_verification_token uuid)
returns table(certificate_number text,learner_name text,course_code text,course_title text,issued_at timestamptz,status text,is_test boolean)
language sql stable security definer set search_path=pg_catalog,public as $$
select c.certificate_number,c.learner_name,c.course_code,c.course_title,c.issued_at,c.status,c.is_test from public.learning_certificates c where c.verification_token=p_verification_token; $$;
revoke all on function public.learning_verify_certificate(uuid) from public;
grant execute on function public.learning_verify_certificate(uuid) to anon,authenticated;
