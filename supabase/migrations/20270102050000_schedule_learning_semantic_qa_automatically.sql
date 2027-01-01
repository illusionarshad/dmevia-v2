create table if not exists private.learning_semantic_qa_scheduler_requests (
  id uuid primary key default gen_random_uuid(),
  course_id uuid not null references public.learning_courses(id) on delete cascade,
  net_request_id bigint not null unique,
  requested_at timestamptz not null default now(),
  request_status text not null default 'queued' check (request_status in ('queued','completed','failed')),
  response_status integer,
  response_summary jsonb,
  completed_at timestamptz
);
alter table private.learning_semantic_qa_scheduler_requests enable row level security;
revoke all on table private.learning_semantic_qa_scheduler_requests from public,anon,authenticated;
grant all on table private.learning_semantic_qa_scheduler_requests to service_role;

create or replace function private.learning_schedule_semantic_qa()
returns integer language plpgsql security definer
set search_path=pg_catalog,public,private,vault,net as $function$
declare v_secret text; v_course record; v_request_id bigint; v_count integer:=0;
begin
  select decrypted_secret into v_secret from vault.decrypted_secrets where name='learning_hub_automation_secret';
  if v_secret is null then raise exception 'learning_hub_automation_secret_missing'; end if;
  for v_course in
    select c.id from public.learning_courses c
    join lateral (select r.id,r.completed_at,r.run_status from private.learning_qa_runs r
      where r.course_id=c.id order by r.created_at desc limit 1) qa on true
    where c.status='draft' and qa.run_status='passed' and qa.completed_at is not null
      and qa.completed_at>=c.updated_at
      and qa.completed_at>=coalesce((select max(l.updated_at) from public.learning_lessons l where l.course_id=c.id),c.updated_at)
      and exists(select 1 from public.learning_lessons l where l.course_id=c.id)
      and not exists(select 1 from public.learning_lessons l where l.course_id=c.id
        and (l.status<>'draft' or l.automated_check_status<>'passed' or l.automated_check_run_id<>qa.id))
      and not exists(
        select 1 from private.learning_semantic_qa_runs sr
        where sr.id=(select latest.id from private.learning_semantic_qa_runs latest
          where latest.course_id=c.id order by latest.created_at desc limit 1)
          and sr.prompt_version='DMEVIA-LEARNING-SEMANTIC-2027-01-02-v1'
          and sr.run_status='completed' and sr.output_summary->>'course_version'=c.version::text
          and sr.created_at>=c.updated_at
          and sr.created_at>=coalesce((select max(l.updated_at) from public.learning_lessons l where l.course_id=c.id),c.updated_at)
          and sr.output_summary->'lesson_versions'=(select coalesce(jsonb_agg(jsonb_build_object('lesson_id',l.id,'version',l.version) order by l.sequence_no),'[]'::jsonb)
            from public.learning_lessons l where l.course_id=c.id)
          and sr.output_summary->'source_snapshot'=(select coalesce(jsonb_agg(jsonb_build_object(
            'id',s.id,'lesson_id',s.lesson_id,'source_version',s.source_version,
            'published_or_effective_date',s.published_or_effective_date,'valid_through',s.valid_through,
            'last_checked_at',s.last_checked_at,'is_current',s.is_current
          ) order by s.lesson_id,s.id),'[]'::jsonb)
            from public.learning_lesson_sources s join public.learning_lessons l on l.id=s.lesson_id where l.course_id=c.id)
      )
      and not exists(select 1 from private.learning_semantic_qa_runs sr
        where sr.course_id=c.id and sr.prompt_version='DMEVIA-LEARNING-SEMANTIC-2027-01-02-v1'
          and sr.run_status='failed'
          and sr.created_at>=greatest(c.updated_at,coalesce((select max(l.updated_at) from public.learning_lessons l where l.course_id=c.id),c.updated_at))
          and sr.created_at>now()-interval '12 hours')
      and not exists(select 1 from private.learning_semantic_qa_scheduler_requests q
        where q.course_id=c.id and q.request_status='queued' and q.requested_at>now()-interval '2 hours')
    order by c.course_code
  loop
    v_request_id:=net.http_post(
      'https://bqdixzojehjsrjjasudd.supabase.co/functions/v1/learning-semantic-qa',
      jsonb_build_object('action','run_course','course_id',v_course.id),'{}'::jsonb,
      jsonb_build_object('Content-Type','application/json','x-dmevia-automation-key',v_secret),120000
    );
    insert into private.learning_semantic_qa_scheduler_requests(course_id,net_request_id,request_status)
    values(v_course.id,v_request_id,'queued');
    v_count:=v_count+1;
  end loop;
  return v_count;
end;
$function$;

create or replace function private.learning_sync_semantic_qa_scheduler_requests()
returns integer language plpgsql security definer
set search_path=pg_catalog,private,net as $function$
declare v_count integer;
begin
  update private.learning_semantic_qa_scheduler_requests s
  set request_status=case when r.status_code between 200 and 299 then 'completed' else 'failed' end,
      response_status=r.status_code,
      response_summary=case when r.content is not null and pg_input_is_valid(r.content,'jsonb')
        then left(r.content,20000)::jsonb
        else jsonb_build_object('error',coalesce(r.error_msg,'non-json response'),'timed_out',coalesce(r.timed_out,false)) end,
      completed_at=now()
  from net._http_response r where r.id=s.net_request_id and s.request_status='queued';
  get diagnostics v_count=row_count;
  return v_count;
end;
$function$;
revoke all on function private.learning_schedule_semantic_qa() from public,anon,authenticated;
revoke all on function private.learning_sync_semantic_qa_scheduler_requests() from public,anon,authenticated;
grant execute on function private.learning_schedule_semantic_qa() to service_role;
grant execute on function private.learning_sync_semantic_qa_scheduler_requests() to service_role;
select cron.schedule('learning-hub-semantic-qa-schedule','15,45 * * * *','select private.learning_schedule_semantic_qa();');
select cron.schedule('learning-hub-semantic-qa-request-sync','*/10 * * * *','select private.learning_sync_semantic_qa_scheduler_requests();');