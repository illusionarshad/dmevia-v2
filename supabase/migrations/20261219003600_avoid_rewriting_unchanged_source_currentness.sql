create or replace function private.learning_refresh_source_currentness()
returns integer language plpgsql security definer
set search_path to 'pg_catalog','public','private'
as $function$
declare v_changed integer;
begin
  update public.learning_lesson_sources
  set is_current=(coalesce(published_or_effective_date,'-infinity'::date)<=current_date and (valid_through is null or valid_through>=current_date))
  where (valid_through is not null or source_version ilike '%future effective%')
    and is_current is distinct from (coalesce(published_or_effective_date,'-infinity'::date)<=current_date and (valid_through is null or valid_through>=current_date));
  get diagnostics v_changed=row_count;
  return v_changed;
end;
$function$;
