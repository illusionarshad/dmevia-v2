-- Reconcile CMS DME MAC state/territory map with the current CMS LCD jurisdiction table.
-- CMS source page last modified 2026-12-29; live HTML source has no archive checksum.
-- Assignment is based on beneficiary permanent residence, not fee schedule locality.
insert into private.dme_dme_mac_jurisdictions(release_id,state_code,state_name,dme_mac_jurisdiction,contractor_name,assignment_basis,source_url)
select r.id,v.state_code,v.state_name,'D','Noridian Healthcare Solutions','beneficiary_permanent_residence','https://www.cms.gov/medicare/coverage/determination-process/local'
from private.dme_rule_releases r
cross join (values ('AS','American Samoa'),('GU','Guam'),('MP','Northern Mariana Islands')) as v(state_code,state_name)
where r.release_version='CMS-DME-MAC-STATE-MAP-2026-12-29'
on conflict(release_id,state_code) do update set state_name=excluded.state_name,dme_mac_jurisdiction='D',contractor_name=excluded.contractor_name,assignment_basis=excluded.assignment_basis,source_url=excluded.source_url;

update private.dme_rule_releases
set metadata=coalesce(metadata,'{}'::jsonb)||jsonb_build_object(
 'source_page_verified_at','2027-01-01',
 'source_page_last_modified','2026-12-29',
 'source_page_url','https://www.cms.gov/medicare/coverage/determination-process/local',
 'verified_state_and_territory_rows',56,
 'territories_added_from_cms_source',jsonb_build_array('AS','GU','MP'),
 'checksum_note','CMS source is a live HTML table; no archive checksum asserted.'
)
where release_version='CMS-DME-MAC-STATE-MAP-2026-12-29'
and validation_status='received';
