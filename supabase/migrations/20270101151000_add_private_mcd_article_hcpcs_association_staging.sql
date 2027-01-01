create table if not exists private.dme_mcd_article_hcpcs (
 id uuid primary key default gen_random_uuid(),release_id uuid not null references private.dme_rule_releases(id) on delete cascade,article_id text not null,article_version text not null,hcpcs_code text not null,hcpcs_code_version text not null,hcpcs_code_group text not null,long_description text,short_description text,is_range boolean not null,source_last_updated timestamptz not null,source_file_sha256 text not null,created_at timestamptz not null default now(),unique(release_id,article_id,article_version,hcpcs_code,hcpcs_code_version,hcpcs_code_group),check(article_id ~ '^[0-9]+$' and article_version ~ '^[0-9]+$'),check(hcpcs_code ~ '^[A-Z0-9]{5}$'),check(source_file_sha256 ~ '^[0-9a-f]{64}$'));
create table if not exists private.dme_mcd_article_hcpcs_groups (
 id uuid primary key default gen_random_uuid(),release_id uuid not null references private.dme_rule_releases(id) on delete cascade,article_id text not null,article_version text not null,hcpcs_code_group text not null,paragraph text,source_last_updated timestamptz not null,source_file_sha256 text not null,created_at timestamptz not null default now(),unique(release_id,article_id,article_version,hcpcs_code_group),check(article_id ~ '^[0-9]+$' and article_version ~ '^[0-9]+$'),check(source_file_sha256 ~ '^[0-9a-f]{64}$'));
alter table private.dme_mcd_article_hcpcs enable row level security;
alter table private.dme_mcd_article_hcpcs_groups enable row level security;
revoke all on private.dme_mcd_article_hcpcs,private.dme_mcd_article_hcpcs_groups from public,anon,authenticated;
grant select,insert,update,delete on private.dme_mcd_article_hcpcs,private.dme_mcd_article_hcpcs_groups to service_role;
create index if not exists dme_mcd_article_hcpcs_code_idx on private.dme_mcd_article_hcpcs(release_id,hcpcs_code);
create index if not exists dme_mcd_article_hcpcs_article_idx on private.dme_mcd_article_hcpcs(release_id,article_id,article_version);
create or replace function public.dmevia_import_mcd_article_hcpcs_batch(p_release_version text,p_rows jsonb)
returns integer language plpgsql security definer set search_path=pg_catalog,private as $$
declare v_release private.dme_rule_releases%rowtype;v_count integer;
begin
 if coalesce(auth.jwt()->>'role','')<>'service_role' then raise exception 'service_role required';end if;
 if jsonb_typeof(p_rows)<>'array' or jsonb_array_length(p_rows)<1 or jsonb_array_length(p_rows)>100 then raise exception 'batch must contain 1-100 rows';end if;
 select * into v_release from private.dme_rule_releases where release_version=p_release_version and source_key='cms_mcd_current_article' and validation_status='received' for update;
 if v_release.id is null then raise exception 'received Article release not found';end if;
 if exists(select 1 from jsonb_array_elements(p_rows) x where coalesce(x->>'article_id','') !~ '^[0-9]+$' or coalesce(x->>'article_version','') !~ '^[0-9]+$' or coalesce(x->>'hcpcs_code','') !~ '^[A-Z0-9]{5}$' or coalesce(x->>'hcpcs_code_version','') !~ '^[0-9]+$' or coalesce(x->>'hcpcs_code_group','') !~ '^[0-9]+$' or coalesce(x->>'is_range','') not in ('true','false') or coalesce(x->>'source_last_updated','') !~ '^\\d{4}-\\d{2}-\\d{2}T') then raise exception 'invalid Article HCPCS association row';end if;
 insert into private.dme_mcd_article_hcpcs(release_id,article_id,article_version,hcpcs_code,hcpcs_code_version,hcpcs_code_group,long_description,short_description,is_range,source_last_updated,source_file_sha256)
 select v_release.id,x->>'article_id',x->>'article_version',upper(x->>'hcpcs_code'),x->>'hcpcs_code_version',x->>'hcpcs_code_group',x->>'long_description',x->>'short_description',(x->>'is_range')::boolean,(x->>'source_last_updated')::timestamptz,x->>'source_file_sha256' from jsonb_array_elements(p_rows) x
 on conflict(release_id,article_id,article_version,hcpcs_code,hcpcs_code_version,hcpcs_code_group) do update set long_description=excluded.long_description,short_description=excluded.short_description,is_range=excluded.is_range,source_last_updated=excluded.source_last_updated,source_file_sha256=excluded.source_file_sha256;
 get diagnostics v_count=row_count;return v_count;
end $$;
revoke all on function public.dmevia_import_mcd_article_hcpcs_batch(text,jsonb) from public,anon,authenticated;
grant execute on function public.dmevia_import_mcd_article_hcpcs_batch(text,jsonb) to service_role;