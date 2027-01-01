alter table private.dme_mcd_article_hcpcs
  add column if not exists range_marker text;

update private.dme_mcd_article_hcpcs
set range_marker = case when is_range then 'B' else 'N' end
where range_marker is null;

alter table private.dme_mcd_article_hcpcs
  alter column range_marker set default 'N',
  alter column range_marker set not null;

alter table private.dme_mcd_article_hcpcs
  drop constraint if exists dme_mcd_article_hcpcs_range_marker_check;

alter table private.dme_mcd_article_hcpcs
  add constraint dme_mcd_article_hcpcs_range_marker_check
  check (range_marker in ('B','E','M','N'));

create or replace function public.dmevia_import_mcd_article_hcpcs_batch(
  p_release_version text,
  p_rows jsonb
) returns integer
language plpgsql
security definer
set search_path to 'pg_catalog', 'private'
as $function$
declare
  v_release private.dme_rule_releases%rowtype;
  v_count integer;
begin
  if coalesce(auth.jwt()->>'role','') <> 'service_role' then
    raise exception 'service_role required';
  end if;

  if jsonb_typeof(p_rows) <> 'array'
     or jsonb_array_length(p_rows) not between 1 and 100 then
    raise exception 'batch must contain 1-100 rows';
  end if;

  select * into v_release
  from private.dme_rule_releases
  where release_version = p_release_version
    and source_key = 'cms_mcd_current_article'
    and validation_status = 'received'
  for update;

  if v_release.id is null then
    raise exception 'received Article release not found';
  end if;

  if exists (
    select 1
    from jsonb_array_elements(p_rows) x
    where coalesce(x->>'article_id','') !~ '^[0-9]+$'
       or coalesce(x->>'article_version','') !~ '^[0-9]+$'
       or coalesce(x->>'hcpc_code_id','') !~ '^[0-9]+$'
       or coalesce(x->>'hcpcs_code_version','') !~ '^[0-9]+$'
       or coalesce(x->>'hcpcs_code_group','') !~ '^[0-9]+$'
       or coalesce(x->>'range','') not in ('B','E','M','N')
       or coalesce(x->>'last_updated','') !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2} '
       or coalesce(x->>'source_file_sha256','') !~ '^[0-9a-f]{64}$'
  ) then
    raise exception 'invalid Article HCPCS association row';
  end if;

  insert into private.dme_mcd_article_hcpcs(
    release_id, article_id, article_version, hcpc_code_id,
    hcpcs_code_version, hcpcs_code_group, long_description,
    short_description, is_range, range_marker,
    source_last_updated, source_file_sha256
  )
  select
    v_release.id,
    x->>'article_id',
    x->>'article_version',
    x->>'hcpc_code_id',
    x->>'hcpcs_code_version',
    x->>'hcpcs_code_group',
    x->>'long_description',
    x->>'short_description',
    (x->>'range') in ('B','E','M'),
    x->>'range',
    (x->>'last_updated')::timestamptz,
    x->>'source_file_sha256'
  from jsonb_array_elements(p_rows) x
  on conflict (
    release_id, article_id, article_version,
    hcpc_code_id, hcpcs_code_version, hcpcs_code_group
  ) do update set
    long_description = excluded.long_description,
    short_description = excluded.short_description,
    is_range = excluded.is_range,
    range_marker = excluded.range_marker,
    source_last_updated = excluded.source_last_updated,
    source_file_sha256 = excluded.source_file_sha256;

  get diagnostics v_count = row_count;
  return v_count;
end
$function$;
