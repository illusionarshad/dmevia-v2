alter table public.supplier_listing_claims drop constraint if exists supplier_listing_claims_provider_unique;
drop index if exists public.supplier_listing_claims_one_open_per_provider;
create unique index supplier_listing_claims_one_open_per_provider
  on public.supplier_listing_claims(cms_provider_id)
  where claim_status in ('pending_review','approved');