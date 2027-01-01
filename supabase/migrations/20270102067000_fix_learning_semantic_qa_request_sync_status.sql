create or replace function private.learning_sync_semantic_qa_scheduler_requests()
returns integer language plpgsql security definer
set search_path=pg_catalog,private,net as $function$
declare v_count integer;
begin
  update private.learning_semantic_qa_scheduler_requests s
  set request_status=case
        when r.status_code between 200 and 299 and r.content is not null
          and pg_input_is_valid(r.content,'jsonb')
          and (r.content::jsonb->>'success')='true'
          and (r.content::jsonb->>'run_status')='completed'
        then 'completed' else 'failed' end,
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
update private.learning_semantic_qa_scheduler_requests
set request_status='failed'
where request_status='completed' and response_summary->>'success'='false';