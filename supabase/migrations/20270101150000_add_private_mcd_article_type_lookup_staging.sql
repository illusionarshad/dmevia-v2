create table if not exists private.dme_mcd_article_type_lookup (
 id uuid primary key default gen_random_uuid(),
 release_id uuid not null references private.dme_rule_releases(id) on delete cascade,
 article_type_id text not null,
 description text not null,
 last_updated date not null,
 source_file_sha256 text not null,
 created_at timestamptz not null default now(),
 unique(release_id,article_type_id),
 check(article_type_id ~ '^[0-9]+$'),
 check(length(btrim(description))>0),
 check(source_file_sha256 ~ '^[0-9a-f]{64}$')
);
alter table private.dme_mcd_article_type_lookup enable row level security;
revoke all on private.dme_mcd_article_type_lookup from public,anon,authenticated;
grant select,insert,update,delete on private.dme_mcd_article_type_lookup to service_role;
create index if not exists dme_mcd_article_type_lookup_release_idx on private.dme_mcd_article_type_lookup(release_id);
create or replace function public.dmevia_import_mcd_article_type_lookup_batch(p_release_version text,p_rows jsonb)
returns integer language plpgsql security definer set search_path=pg_catalog,private
as $$
declare v_release private.dme_rule_releases%rowtype; v_count integer;
begin
 if coalesce(auth.jwt()->>'role','')<>'service_role' then raise exception 'service_role required'; end if;
 if jsonb_typeof(p_rows)<>'array' or jsonb_array_length(p_rows)<1 or jsonb_array_length(p_rows)>100 then raise exception 'batch must contain 1-100 rows'; end if;
 select * into v_release from private.dme_rule_releases where release_version=p_release_version and source_key='cms_mcd_current_article' and validation_status='received' for update;
 if v_release.id is null then raise exception 'received Article release not found'; end if;
 if exists(select 1 from jsonb_array_elements(p_rows) x where coalesce(x->>'article_type_id','') !~ '^[0-9]+$' or length(btrim(coalesce(x->>'description','')))=0 or coalesce(x->>'last_updated','') !~ '^\\d{4}-\\d{2}-\\d{2}$' or coalesce(x->>'source_file_sha256','') !~ '^[0-9a-f]{64}$') then raise exception 'invalid Article type lookup row'; end if;
 if exists(select 1 from jsonb_array_elements(p_rows) x group by x->>'article_type_id' having count(*)>1) then raise exception 'duplicate Article type id in batch'; end if;
 insert into private.dme_mcd_article_type_lookup(release_id,article_type_id,description,last_updated,source_file_sha256)
 select v_release.id,x->>'article_type_id',x->>'description',(x->>'last_updated')::date,x->>'source_file_sha256' from jsonb_array_elements(p_rows) x
 on conflict(release_id,article_type_id) do update set description=excluded.description,last_updated=excluded.last_updated,source_file_sha256=excluded.source_file_sha256;
 get diagnostics v_count=row_count; return v_count;
end $$;
revoke all on function public.dmevia_import_mcd_article_type_lookup_batch(text,jsonb) from public,anon,authenticated;
grant execute on function public.dmevia_import_mcd_article_type_lookup_batch(text,jsonb) to service_role;