create or replace function public.dmevia_register_mcd_lcd_archive(
 p_release_version text,p_checksum_sha256 text,p_document_count integer,p_hcpcs_association_count integer
) returns boolean language plpgsql security definer set search_path=pg_catalog,private,public as $$
begin
 if coalesce(auth.jwt()->>'role','')<>'service_role' then raise exception 'service_role required'; end if;
 if p_checksum_sha256 !~ '^[a-f0-9]{64}$' or p_document_count<>58 or p_hcpcs_association_count<>1917 then
  raise exception 'MCD archive checksum or source counts failed validation';
 end if;
 update private.dme_rule_releases
 set checksum_sha256=p_checksum_sha256,
     metadata=coalesce(metadata,'{}'::jsonb)||jsonb_build_object(
       'archive_sha256',p_checksum_sha256,
       'active_dme_mac_lcd_documents',p_document_count,
       'hcpcs_level_ii_associations',p_hcpcs_association_count,
       'archive_verified_at',now(),
       'cpt_descriptions_excluded',true
     )
 where source_key='cms_mcd_current_lcd' and release_version=p_release_version and validation_status='received';
 if not found then raise exception 'MCD release missing or not in received staging state'; end if;
 return true;
end;$$;
revoke all on function public.dmevia_register_mcd_lcd_archive(text,text,integer,integer) from public,anon,authenticated;
grant execute on function public.dmevia_register_mcd_lcd_archive(text,text,integer,integer) to service_role;