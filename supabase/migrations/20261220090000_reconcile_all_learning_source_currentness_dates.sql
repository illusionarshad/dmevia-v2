-- Reconcile currentness for every registered source, not only sources whose
-- version text contains "future effective" or which have a valid_through date.
-- This prevents future-effective sources (for example, CY 2027 fee schedules)
-- from remaining marked current merely because their metadata was not tagged.
create or replace function private.learning_refresh_source_currentness()
returns integer
language plpgsql
security definer
set search_path = pg_catalog, public, private
as $function$
declare
  v_changed integer;
begin
  update public.learning_lesson_sources
  set is_current = (
    coalesce(published_or_effective_date, '-infinity'::date) <= current_date
    and (valid_through is null or valid_through >= current_date)
  )
  where is_current is distinct from (
    coalesce(published_or_effective_date, '-infinity'::date) <= current_date
    and (valid_through is null or valid_through >= current_date)
  );

  get diagnostics v_changed = row_count;
  return v_changed;
end;
$function$;