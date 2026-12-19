create or replace function public.learning_hub_validate_automation_secret(p_candidate text)
returns boolean language sql security definer
set search_path to 'pg_catalog','vault'
as $function$
  select p_candidate is not null and exists(select 1 from vault.decrypted_secrets where name='learning_hub_automation_secret' and decrypted_secret=p_candidate);
$function$;
revoke all on function public.learning_hub_validate_automation_secret(text) from public,anon,authenticated;
grant execute on function public.learning_hub_validate_automation_secret(text) to service_role;

create table if not exists private.learning_qa_scheduler_requests (
  id uuid primary key default gen_random_uuid(),
  course_id uuid not null references public.learning_courses(id) on delete cascade,
  net_request_id bigint,
  requested_at timestamptz not null default now(),
  request_status text not null default 'queued' check(request_status in ('queued','completed','failed'))
);
create index if not exists learning_qa_scheduler_requests_course_time_idx on private.learning_qa_scheduler_requests(course_id,requested_at desc);

create or replace function private.learning_schedule_automated_course_qa()
returns integer language plpgsql security definer
set search_path to 'pg_catalog','public','private','vault','net'
as $function$
declare v_secret text;v_course record;v_request_id bigint;v_count integer:=0;
begin
  select decrypted_secret into v_secret from vault.decrypted_secrets where name='learning_hub_automation_secret';
  if v_secret is null then raise exception 'learning_hub_automation_secret_missing'; end if;
  for v_course in select id from public.learning_courses where status='draft' order by course_code loop
    v_request_id:=net.http_post('https://bqdixzojehjsrjjasudd.supabase.co/functions/v1/learning-regulatory-qa',
      jsonb_build_object('action','run_course','course_id',v_course.id),'{}'::jsonb,
      jsonb_build_object('Content-Type','application/json','x-dmevia-automation-key',v_secret),120000);
    insert into private.learning_qa_scheduler_requests(course_id,net_request_id,request_status) values(v_course.id,v_request_id,'queued');
    v_count:=v_count+1;
  end loop;
  return v_count;
end;
$function$;
revoke all on function private.learning_schedule_automated_course_qa() from public,anon,authenticated;
grant execute on function private.learning_schedule_automated_course_qa() to service_role;

do $$
declare v_job_id bigint;
begin
  select jobid into v_job_id from cron.job where jobname='learning-hub-automated-qa-daily';
  if v_job_id is not null then perform cron.unschedule(v_job_id); end if;
  perform cron.schedule('learning-hub-automated-qa-daily','30 0 * * *','select private.learning_schedule_automated_course_qa();');
end $$;
