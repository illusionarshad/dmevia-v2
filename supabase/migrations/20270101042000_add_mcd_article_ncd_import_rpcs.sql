create or replace function public.dmevia_import_mcd_article_metadata_batch(p_release_version text,p_rows jsonb)
returns integer language plpgsql security definer set search_path=private,public as $$
declare v_release uuid; v_count integer;
begin
 if auth.role() <> 'service_role' then raise exception 'service role required'; end if;
 if jsonb_typeof(p_rows)<>'array' or jsonb_array_length(p_rows)>100 then raise exception 'batch must contain 1-100 rows'; end if;
 select id into v_release from private.dme_rule_releases where release_version=p_release_version and source_key='cms_mcd_current_article' and validation_status='received';
 if v_release is null then raise exception 'unregistered or non-staging Article release'; end if;
 insert into private.dme_mcd_article_documents(release_id,article_id,article_version,article_type,title,publication_date,effective_date,end_date,status,last_updated_date,key_article,article_revision_end_date,date_retired,icd10_document,cms_coverage_policy_reference,display_id,source_url,source_file_sha256)
 select v_release,x.article_id,(x.article_version)::int,x.article_type,x.title,nullif(x.publication_date,'')::date,nullif(x.effective_date,'')::date,nullif(x.end_date,'')::date,x.status,nullif(x.last_updated_date,'')::date,
 case when x.key_article in ('Y','y','true','1') then true when x.key_article in ('N','n','false','0','') then false else null end,
 nullif(x.article_revision_end_date,'')::date,nullif(x.date_retired,'')::date,
 case when x.icd10_document in ('Y','y','true','1') then true when x.icd10_document in ('N','n','false','0') then false else null end,
 nullif(x.cms_coverage_policy_reference,''),nullif(x.display_id,''),x.source_url,x.source_file_sha256
 from jsonb_to_recordset(p_rows) as x(article_id text,article_version text,article_type text,title text,publication_date text,effective_date text,end_date text,status text,last_updated_date text,key_article text,article_revision_end_date text,date_retired text,icd10_document text,cms_coverage_policy_reference text,display_id text,source_url text,source_file_sha256 text)
 where x.article_id is not null and x.article_version ~ '^[0-9]+$' and x.article_type is not null and x.title is not null and x.status in ('A','R') and coalesce(x.display_id,'')=''
 on conflict(release_id,article_id,article_version) do update set article_type=excluded.article_type,title=excluded.title,publication_date=excluded.publication_date,effective_date=excluded.effective_date,end_date=excluded.end_date,status=excluded.status,last_updated_date=excluded.last_updated_date,key_article=excluded.key_article,article_revision_end_date=excluded.article_revision_end_date,date_retired=excluded.date_retired,icd10_document=excluded.icd10_document,cms_coverage_policy_reference=excluded.cms_coverage_policy_reference,source_url=excluded.source_url,source_file_sha256=excluded.source_file_sha256;
 get diagnostics v_count=row_count; return v_count;
end $$;
create or replace function public.dmevia_import_mcd_ncd_metadata_batch(p_release_version text,p_rows jsonb)
returns integer language plpgsql security definer set search_path=private,public as $$
declare v_release uuid; v_count integer;
begin
 if auth.role() <> 'service_role' then raise exception 'service role required'; end if;
 if jsonb_typeof(p_rows)<>'array' or jsonb_array_length(p_rows)>100 then raise exception 'batch must contain 1-100 rows'; end if;
 select id into v_release from private.dme_rule_releases where release_version=p_release_version and source_key='cms_mcd_current_ncd' and validation_status='received';
 if v_release is null then raise exception 'unregistered or non-staging NCD release'; end if;
 insert into private.dme_mcd_ncd_documents(release_id,ncd_id,ncd_version,national_coverage_type,coverage_level_code,manual_section,manual_section_title,effective_date,implementation_date,termination_date,item_service_description,indications_limitations,cross_reference_text,other_text,transmittal_number,transmittal_issue_date,transmittal_url,change_request_number,publication_code,revision_history_text,under_review,lab_ncd,keyword,created_timestamp,last_updated_timestamp,last_cleared_timestamp,ama_cpt_notice,source_url,source_file_sha256)
 select v_release,x.ncd_id,(x.ncd_version)::int,(x.national_coverage_type)::boolean,x.coverage_level_code,x.manual_section,x.manual_section_title,x.effective_date::date,nullif(x.implementation_date,'')::date,nullif(x.termination_date,'')::date,x.item_service_description,x.indications_limitations,x.cross_reference_text,x.other_text,x.transmittal_number,nullif(x.transmittal_issue_date,'')::date,x.transmittal_url,x.change_request_number,x.publication_code,x.revision_history_text,(x.under_review)::boolean,(x.lab_ncd)::boolean,x.keyword,x.created_timestamp::timestamptz,x.last_updated_timestamp::timestamptz,x.last_cleared_timestamp::timestamptz,(x.ama_cpt_notice)::boolean,x.source_url,x.source_file_sha256
 from jsonb_to_recordset(p_rows) as x(ncd_id text,ncd_version text,national_coverage_type text,coverage_level_code text,manual_section text,manual_section_title text,effective_date text,implementation_date text,termination_date text,item_service_description text,indications_limitations text,cross_reference_text text,other_text text,transmittal_number text,transmittal_issue_date text,transmittal_url text,change_request_number text,publication_code text,revision_history_text text,under_review text,lab_ncd text,keyword text,created_timestamp text,last_updated_timestamp text,last_cleared_timestamp text,ama_cpt_notice text,source_url text,source_file_sha256 text)
 where x.ncd_id is not null and x.ncd_version ~ '^[0-9]+$' and x.coverage_level_code in ('1','2','3') and x.manual_section is not null and x.effective_date is not null and x.publication_code is not null;
 get diagnostics v_count=row_count; return v_count;
end $$;
create or replace function public.dmevia_import_mcd_ncd_benefit_batch(p_release_version text,p_rows jsonb)
returns integer language plpgsql security definer set search_path=private,public as $$
declare v_count integer;
begin
 if auth.role() <> 'service_role' then raise exception 'service role required'; end if;
 if jsonb_typeof(p_rows)<>'array' or jsonb_array_length(p_rows)>100 then raise exception 'batch must contain 1-100 rows'; end if;
 if not exists(select 1 from private.dme_rule_releases where release_version=p_release_version and source_key='cms_mcd_current_ncd' and validation_status='received') then raise exception 'unregistered or non-staging NCD release'; end if;
 insert into private.dme_mcd_ncd_benefit_categories(ncd_document_id,benefit_category_code,created_timestamp,last_updated_timestamp)
 select d.id,x.benefit_category_code,x.created_timestamp::timestamptz,x.last_updated_timestamp::timestamptz
 from jsonb_to_recordset(p_rows) as x(ncd_id text,ncd_version text,benefit_category_code text,created_timestamp text,last_updated_timestamp text)
 join private.dme_rule_releases r on r.release_version=p_release_version and r.source_key='cms_mcd_current_ncd'
 join private.dme_mcd_ncd_documents d on d.release_id=r.id and d.ncd_id=x.ncd_id and d.ncd_version=x.ncd_version::int
 where x.benefit_category_code is not null
 on conflict(ncd_document_id,benefit_category_code) do update set last_updated_timestamp=excluded.last_updated_timestamp;
 get diagnostics v_count=row_count; return v_count;
end $$;
revoke all on function public.dmevia_import_mcd_article_metadata_batch(text,jsonb),public.dmevia_import_mcd_ncd_metadata_batch(text,jsonb),public.dmevia_import_mcd_ncd_benefit_batch(text,jsonb) from public,anon,authenticated;
grant execute on function public.dmevia_import_mcd_article_metadata_batch(text,jsonb),public.dmevia_import_mcd_ncd_metadata_batch(text,jsonb),public.dmevia_import_mcd_ncd_benefit_batch(text,jsonb) to service_role;
