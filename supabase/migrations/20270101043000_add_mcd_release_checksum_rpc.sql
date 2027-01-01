create or replace function public.dmevia_set_mcd_release_checksum(p_release_version text,p_checksum_sha256 text,p_received_at timestamptz default now())
returns boolean language plpgsql security definer set search_path=private,public as $$
begin
 if auth.role()<>'service_role' then raise exception 'service role required'; end if;
 if p_checksum_sha256 !~ '^[a-f0-9]{64}$' then raise exception 'invalid SHA-256'; end if;
 update private.dme_rule_releases set checksum_sha256=p_checksum_sha256,
 metadata=metadata||jsonb_build_object('archive_sha256',p_checksum_sha256,'source_upload_verified_by_admin',true,'source_upload_received_at',p_received_at)
 where release_version=p_release_version and validation_status='received'
 and (checksum_sha256 is null or checksum_sha256=p_checksum_sha256);
 if not found then raise exception 'release missing, not staging, or checksum conflict'; end if;
 return true;
end $$;
revoke all on function public.dmevia_set_mcd_release_checksum(text,text,timestamptz) from public,anon,authenticated;
grant execute on function public.dmevia_set_mcd_release_checksum(text,text,timestamptz) to service_role;