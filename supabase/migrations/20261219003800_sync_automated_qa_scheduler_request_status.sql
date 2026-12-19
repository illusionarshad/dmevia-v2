create or replace function private.learning_sync_qa_scheduler_requests()
returns integer language plpgsql security definer
set search_path to 'pg_catalog','private','net'
as $function$
declare v_count integer;
begin
  update private.learning_qa_scheduler_requests s
  set request_status=case when r.status_code between 200 and 299 then 'completed' else 'failed' end
  from net._http_response r
  where r.id=s.net_request_id and s.request_status='queued';
  get diagnostics v_count=row_count;
  return v_count;
end;
$function$;
revoke all on function private.learning_sync_qa_scheduler_requests() from public,anon,authenticated;
grant execute on function private.learning_sync_qa_scheduler_requests() to service_role;
do $$
declare v_job_id bigint;
begin
  select jobid into v_job_id from cron.job where jobname='learning-hub-qa-request-sync';
  if v_job_id is not null then perform cron.unschedule(v_job_id); end if;
  perform cron.schedule('learning-hub-qa-request-sync','*/10 * * * *','select private.learning_sync_qa_scheduler_requests();');
end $$;
