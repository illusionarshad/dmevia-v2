alter table public.learning_lesson_sources add column if not exists valid_through date;
alter table public.learning_lesson_sources drop constraint if exists learning_lesson_sources_validity_range_check;
alter table public.learning_lesson_sources add constraint learning_lesson_sources_validity_range_check check (valid_through is null or published_or_effective_date is null or valid_through >= published_or_effective_date);

update public.learning_lesson_sources set valid_through='2026-12-19',source_version='CMS MCD LCD L33789 v38; effective 2025-10-01 through 2026-12-19' where source_url='https://www.cms.gov/medicare-coverage-database/view/lcd.aspx?lcdid=33789&ver=38';

insert into public.learning_lesson_sources (lesson_id,source_name,source_url,source_type,jurisdiction,source_version,published_or_effective_date,valid_through,last_checked_at,verification_notes,is_current)
select l.id,'CMS LCD L33789 — Power Mobility Devices (version 49; future effective 2026-12-20)','https://www.cms.gov/medicare-coverage-database/view/lcd.aspx?lcdid=33789&ver=49','official_guidance','United States','CMS MCD LCD L33789 v49; future effective 2026-12-20 (as of 2026-12-19)','2026-12-20',null,now(),'CMS MCD lists version 49 as future effective 2026-12-20; version 38 remains in effect through 2026-12-19. The daily currentness job activates v49 on its effective date and expires v38.',false
from public.learning_lessons l where l.lesson_code='C3-L01' and not exists (select 1 from public.learning_lesson_sources s where s.lesson_id=l.id and s.source_url='https://www.cms.gov/medicare-coverage-database/view/lcd.aspx?lcdid=33789&ver=49');

create or replace function private.learning_refresh_source_currentness()
returns integer language plpgsql security definer
set search_path to 'pg_catalog','public','private'
as $function$
declare v_changed integer;
begin
  update public.learning_lesson_sources
  set is_current=(coalesce(published_or_effective_date,'-infinity'::date)<=current_date and (valid_through is null or valid_through>=current_date))
  where valid_through is not null or source_version ilike '%future effective%';
  get diagnostics v_changed=row_count;
  return v_changed;
end;
$function$;
revoke all on function private.learning_refresh_source_currentness() from public,anon,authenticated;
grant execute on function private.learning_refresh_source_currentness() to service_role;

do $$
declare v_job_id bigint;
begin
  select jobid into v_job_id from cron.job where jobname='learning-source-currentness-daily';
  if v_job_id is not null then perform cron.unschedule(v_job_id); end if;
  perform cron.schedule('learning-source-currentness-daily','5 0 * * *','select private.learning_refresh_source_currentness();');
end $$;
select private.learning_refresh_source_currentness();
