-- Cover foreign-key lookups on private pre-bill staging tables.
create index if not exists dme_hcpcs_requirements_release_id_idx
  on private.dme_hcpcs_requirements(release_id);

create index if not exists dme_rule_releases_supersedes_release_id_idx
  on private.dme_rule_releases(supersedes_release_id);
