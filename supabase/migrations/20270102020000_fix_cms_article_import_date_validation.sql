-- Correct date validation in CMS Article association import RPCs.
-- Use POSIX digit classes instead of over-escaped backslash sequences.
create or replace function public.dmevia_import_mcd_article_hcpcs_groups_batch(p_release_version text, p_rows jsonb)
returns integer language plpgsql security definer set search_path to 'pg_catalog','private'
as $function$
declare v_release private.dme_rule_releases%rowtype; v_count integer;
begin
 if coalesce(auth.jwt()->>'role','') <> 'service_role' then raise exception 'service_role required'; end if;
 if jsonb_typeof(p_rows) <> 'array' or jsonb_array_length(p_rows) not between 1 and 100 then raise exception 'batch must contain 1-100 rows'; end if;
 select * into v_release from private.dme_rule_releases where release_version=p_release_version and source_key='cms_mcd_current_article' and validation_status='received' for update;
 if v_release.id is null then raise exception 'received Article release not found'; end if;
 if exists(select 1 from jsonb_array_elements(p_rows) x where coalesce(x->>'article_id','') !~ '^[0-9]+$' or coalesce(x->>'article_version','') !~ '^[0-9]+$' or coalesce(x->>'hcpc_code_group','') !~ '^[0-9]+$' or coalesce(x->>'last_updated','') !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2} ' or coalesce(x->>'source_file_sha256','') !~ '^[0-9a-f]{64}$') then raise exception 'invalid Article HCPCS group row'; end if;
 insert into private.dme_mcd_article_hcpcs_groups(release_id,article_id,article_version,hcpcs_code_group,paragraph,source_last_updated,source_file_sha256)
 select v_release.id,x->>'article_id',x->>'article_version',x->>'hcpc_code_group',nullif(x->>'paragraph',''),(x->>'last_updated')::timestamptz,x->>'source_file_sha256' from jsonb_array_elements(p_rows) x
 on conflict(release_id,article_id,article_version,hcpcs_code_group) do update set paragraph=excluded.paragraph,source_last_updated=excluded.source_last_updated,source_file_sha256=excluded.source_file_sha256;
 get diagnostics v_count=row_count; return v_count;
end
$function$;

create or replace function public.dmevia_import_mcd_article_contractors_batch(p_release_version text, p_rows jsonb)
returns integer language plpgsql security definer set search_path to 'pg_catalog','private'
as $function$
declare v_release private.dme_rule_releases%rowtype; v_count integer;
begin
 if coalesce(auth.jwt()->>'role','') <> 'service_role' then raise exception 'service_role required'; end if;
 if jsonb_typeof(p_rows) <> 'array' or jsonb_array_length(p_rows) not between 1 and 100 then raise exception 'batch must contain 1-100 rows'; end if;
 select * into v_release from private.dme_rule_releases where release_version=p_release_version and source_key='cms_mcd_current_article' and validation_status='received' for update;
 if v_release.id is null then raise exception 'received Article release not found'; end if;
 if exists(select 1 from jsonb_array_elements(p_rows) x where coalesce(x->>'article_id','') !~ '^[0-9]+$' or coalesce(x->>'article_version','') !~ '^[0-9]+$' or coalesce(x->>'article_type','') !~ '^[0-9]+$' or coalesce(x->>'contractor_id','') !~ '^[0-9]+$' or coalesce(x->>'contractor_type_id','') !~ '^[0-9]+$' or coalesce(x->>'contractor_version','') !~ '^[0-9]+$' or coalesce(x->>'last_updated','') !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2} ' or coalesce(x->>'source_file_sha256','') !~ '^[0-9a-f]{64}$') then raise exception 'invalid Article contractor row'; end if;
 insert into private.dme_mcd_article_contractors(release_id,article_id,article_version,article_type_id,contractor_id,contractor_type_id,contractor_version,source_last_updated,source_file_sha256)
 select v_release.id,x->>'article_id',x->>'article_version',x->>'article_type',x->>'contractor_id',x->>'contractor_type_id',x->>'contractor_version',(x->>'last_updated')::timestamptz,x->>'source_file_sha256' from jsonb_array_elements(p_rows) x
 on conflict(release_id,article_id,article_version,contractor_id,contractor_type_id,contractor_version) do update set article_type_id=excluded.article_type_id,source_last_updated=excluded.source_last_updated,source_file_sha256=excluded.source_file_sha256;
 get diagnostics v_count=row_count; return v_count;
end
$function$;

create or replace function public.dmevia_import_mcd_article_primary_jurisdictions_batch(p_release_version text, p_rows jsonb)
returns integer language plpgsql security definer set search_path to 'pg_catalog','private'
as $function$
declare v_release private.dme_rule_releases%rowtype; v_count integer;
begin
 if coalesce(auth.jwt()->>'role','') <> 'service_role' then raise exception 'service_role required'; end if;
 if jsonb_typeof(p_rows) <> 'array' or jsonb_array_length(p_rows) not between 1 and 100 then raise exception 'batch must contain 1-100 rows'; end if;
 select * into v_release from private.dme_rule_releases where release_version=p_release_version and source_key='cms_mcd_current_article' and validation_status='received' for update;
 if v_release.id is null then raise exception 'received Article release not found'; end if;
 if exists(select 1 from jsonb_array_elements(p_rows) x where coalesce(x->>'article_id','') !~ '^[0-9]+$' or coalesce(x->>'article_version','') !~ '^[0-9]+$' or coalesce(x->>'state_id','') !~ '^[0-9]+$' or coalesce(x->>'last_updated','') !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2} ' or coalesce(x->>'source_file_sha256','') !~ '^[0-9a-f]{64}$') then raise exception 'invalid Article primary jurisdiction row'; end if;
 insert into private.dme_mcd_article_primary_jurisdictions(release_id,article_id,article_version,state_id,source_last_updated,source_file_sha256)
 select v_release.id,x->>'article_id',x->>'article_version',x->>'state_id',(x->>'last_updated')::timestamptz,x->>'source_file_sha256' from jsonb_array_elements(p_rows) x
 on conflict(release_id,article_id,article_version,state_id) do update set source_last_updated=excluded.source_last_updated,source_file_sha256=excluded.source_file_sha256;
 get diagnostics v_count=row_count; return v_count;
end
$function$;

create or replace function public.dmevia_import_mcd_article_type_lookup_batch(p_release_version text, p_rows jsonb)
returns integer language plpgsql security definer set search_path to 'pg_catalog','private'
as $function$
declare v_release private.dme_rule_releases%rowtype; v_count integer;
begin
 if coalesce(auth.jwt()->>'role','') <> 'service_role' then raise exception 'service_role required'; end if;
 if jsonb_typeof(p_rows) <> 'array' or jsonb_array_length(p_rows) not between 1 and 100 then raise exception 'batch must contain 1-100 rows'; end if;
 select * into v_release from private.dme_rule_releases where release_version=p_release_version and source_key='cms_mcd_current_article' and validation_status='received' for update;
 if v_release.id is null then raise exception 'received Article release not found'; end if;
 if exists(select 1 from jsonb_array_elements(p_rows) x where coalesce(x->>'article_type_id','') !~ '^[0-9]+$' or btrim(coalesce(x->>'description',''))='' or coalesce(x->>'last_updated','') !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}( |$)' or coalesce(x->>'source_file_sha256','') !~ '^[0-9a-f]{64}$') then raise exception 'invalid Article type lookup row'; end if;
 insert into private.dme_mcd_article_type_lookup(release_id,article_type_id,description,last_updated,source_file_sha256)
 select v_release.id,x->>'article_type_id',x->>'description',left(x->>'last_updated',10)::date,x->>'source_file_sha256' from jsonb_array_elements(p_rows) x
 on conflict(release_id,article_type_id) do update set description=excluded.description,last_updated=excluded.last_updated,source_file_sha256=excluded.source_file_sha256;
 get diagnostics v_count=row_count; return v_count;
end
$function$;
