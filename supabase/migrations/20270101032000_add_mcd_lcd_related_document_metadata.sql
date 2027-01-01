-- Stage CMS LCD related article/NCD references and revision dates only.
-- Full article/NCD policy content and revision narrative HTML are intentionally excluded.
create table if not exists private.dme_mcd_lcd_related_articles (
 id uuid primary key default gen_random_uuid(),
 lcd_document_id uuid not null references private.dme_mcd_lcd_documents(id) on delete cascade,
 related_number integer not null,
 article_id text not null,
 article_version integer not null,
 contractor_id text not null,
 source_last_updated date,
 source_url text not null,
 created_at timestamptz not null default now(),
 unique(lcd_document_id,related_number,article_id,article_version,contractor_id)
);
create table if not exists private.dme_mcd_lcd_related_ncds (
 id uuid primary key default gen_random_uuid(),
 lcd_document_id uuid not null references private.dme_mcd_lcd_documents(id) on delete cascade,
 related_number integer not null,
 ncd_id text not null,
 ncd_version integer not null,
 source_last_updated date,
 source_url text not null,
 created_at timestamptz not null default now(),
 unique(lcd_document_id,related_number,ncd_id,ncd_version)
);
create table if not exists private.dme_mcd_lcd_revision_history (
 id uuid primary key default gen_random_uuid(),
 lcd_document_id uuid not null references private.dme_mcd_lcd_documents(id) on delete cascade,
 revision_number integer not null,
 revision_date date not null,
 source_last_updated date,
 source_url text not null,
 created_at timestamptz not null default now(),
 unique(lcd_document_id,revision_number,revision_date)
);
alter table private.dme_mcd_lcd_related_articles enable row level security;
alter table private.dme_mcd_lcd_related_ncds enable row level security;
alter table private.dme_mcd_lcd_revision_history enable row level security;
revoke all on private.dme_mcd_lcd_related_articles,private.dme_mcd_lcd_related_ncds,private.dme_mcd_lcd_revision_history from public,anon,authenticated;
grant select,insert,update,delete on private.dme_mcd_lcd_related_articles,private.dme_mcd_lcd_related_ncds,private.dme_mcd_lcd_revision_history to service_role;
create index if not exists dme_mcd_lcd_related_articles_doc_idx on private.dme_mcd_lcd_related_articles(lcd_document_id);
create index if not exists dme_mcd_lcd_related_ncds_doc_idx on private.dme_mcd_lcd_related_ncds(lcd_document_id);
create index if not exists dme_mcd_lcd_revision_history_doc_idx on private.dme_mcd_lcd_revision_history(lcd_document_id,revision_date);

create or replace function public.dmevia_import_mcd_lcd_related_articles_batch(p_release_version text,p_rows jsonb)
returns integer language plpgsql security definer set search_path=pg_catalog,private,public as $$
declare v_release_id uuid; v_count integer;
begin
 if coalesce(auth.jwt()->>'role','')<>'service_role' then raise exception 'service_role required'; end if;
 if jsonb_typeof(p_rows)<>'array' or jsonb_array_length(p_rows)>200 then raise exception 'Expected at most 200 related article references'; end if;
 select id into v_release_id from private.dme_rule_releases where source_key='cms_mcd_current_lcd' and release_version=p_release_version and validation_status='received';
 if v_release_id is null then raise exception 'MCD release missing or not received'; end if;
 if exists(select 1 from jsonb_array_elements(p_rows) x where coalesce(x->>'article_id','')='' or coalesce(x->>'contractor_id','')='' or coalesce(x->>'source_url','') not like 'https://%cms.gov/%' or nullif(x->>'article_version','') is null or nullif(x->>'related_number','') is null) then raise exception 'Invalid related article reference'; end if;
 insert into private.dme_mcd_lcd_related_articles(lcd_document_id,related_number,article_id,article_version,contractor_id,source_last_updated,source_url)
 select d.id,(x->>'related_number')::integer,x->>'article_id',(x->>'article_version')::integer,x->>'contractor_id',nullif(x->>'source_last_updated','')::date,x->>'source_url'
 from jsonb_array_elements(p_rows) x join private.dme_mcd_lcd_documents d on d.release_id=v_release_id and d.lcd_id=x->>'lcd_id' and d.lcd_version=(x->>'lcd_version')::integer
 on conflict(lcd_document_id,related_number,article_id,article_version,contractor_id) do update set source_last_updated=excluded.source_last_updated,source_url=excluded.source_url;
 get diagnostics v_count=row_count; return v_count;
end;$$;

create or replace function public.dmevia_import_mcd_lcd_related_ncds_batch(p_release_version text,p_rows jsonb)
returns integer language plpgsql security definer set search_path=pg_catalog,private,public as $$
declare v_release_id uuid; v_count integer;
begin
 if coalesce(auth.jwt()->>'role','')<>'service_role' then raise exception 'service_role required'; end if;
 if jsonb_typeof(p_rows)<>'array' or jsonb_array_length(p_rows)>200 then raise exception 'Expected at most 200 related NCD references'; end if;
 select id into v_release_id from private.dme_rule_releases where source_key='cms_mcd_current_lcd' and release_version=p_release_version and validation_status='received';
 if v_release_id is null then raise exception 'MCD release missing or not received'; end if;
 if exists(select 1 from jsonb_array_elements(p_rows) x where coalesce(x->>'ncd_id','')='' or coalesce(x->>'source_url','') not like 'https://%cms.gov/%' or nullif(x->>'ncd_version','') is null or nullif(x->>'related_number','') is null) then raise exception 'Invalid related NCD reference'; end if;
 insert into private.dme_mcd_lcd_related_ncds(lcd_document_id,related_number,ncd_id,ncd_version,source_last_updated,source_url)
 select d.id,(x->>'related_number')::integer,x->>'ncd_id',(x->>'ncd_version')::integer,nullif(x->>'source_last_updated','')::date,x->>'source_url'
 from jsonb_array_elements(p_rows) x join private.dme_mcd_lcd_documents d on d.release_id=v_release_id and d.lcd_id=x->>'lcd_id' and d.lcd_version=(x->>'lcd_version')::integer
 on conflict(lcd_document_id,related_number,ncd_id,ncd_version) do update set source_last_updated=excluded.source_last_updated,source_url=excluded.source_url;
 get diagnostics v_count=row_count; return v_count;
end;$$;

create or replace function public.dmevia_import_mcd_lcd_revision_history_batch(p_release_version text,p_rows jsonb)
returns integer language plpgsql security definer set search_path=pg_catalog,private,public as $$
declare v_release_id uuid; v_count integer;
begin
 if coalesce(auth.jwt()->>'role','')<>'service_role' then raise exception 'service_role required'; end if;
 if jsonb_typeof(p_rows)<>'array' or jsonb_array_length(p_rows)>200 then raise exception 'Expected at most 200 revision history dates'; end if;
 select id into v_release_id from private.dme_rule_releases where source_key='cms_mcd_current_lcd' and release_version=p_release_version and validation_status='received';
 if v_release_id is null then raise exception 'MCD release missing or not received'; end if;
 if exists(select 1 from jsonb_array_elements(p_rows) x where coalesce(x->>'revision_date','') !~ '^\\d{4}-\\d{2}-\\d{2}$' or coalesce(x->>'source_url','') not like 'https://%cms.gov/%' or nullif(x->>'revision_number','') is null) then raise exception 'Invalid LCD revision history date'; end if;
 insert into private.dme_mcd_lcd_revision_history(lcd_document_id,revision_number,revision_date,source_last_updated,source_url)
 select d.id,(x->>'revision_number')::integer,(x->>'revision_date')::date,nullif(x->>'source_last_updated','')::date,x->>'source_url'
 from jsonb_array_elements(p_rows) x join private.dme_mcd_lcd_documents d on d.release_id=v_release_id and d.lcd_id=x->>'lcd_id' and d.lcd_version=(x->>'lcd_version')::integer
 on conflict(lcd_document_id,revision_number,revision_date) do update set source_last_updated=excluded.source_last_updated,source_url=excluded.source_url;
 get diagnostics v_count=row_count; return v_count;
end;$$;

revoke all on function public.dmevia_import_mcd_lcd_related_articles_batch(text,jsonb) from public,anon,authenticated;
revoke all on function public.dmevia_import_mcd_lcd_related_ncds_batch(text,jsonb) from public,anon,authenticated;
revoke all on function public.dmevia_import_mcd_lcd_revision_history_batch(text,jsonb) from public,anon,authenticated;
grant execute on function public.dmevia_import_mcd_lcd_related_articles_batch(text,jsonb) to service_role;
grant execute on function public.dmevia_import_mcd_lcd_related_ncds_batch(text,jsonb) to service_role;
grant execute on function public.dmevia_import_mcd_lcd_revision_history_batch(text,jsonb) to service_role;