drop policy if exists "Approved supplier members can submit listing claims" on public.supplier_listing_claims;
revoke insert on public.supplier_listing_claims from authenticated;
alter table public.supplier_locations
  add column if not exists claim_verification_status text not null default 'unverified'
    check (claim_verification_status in ('unverified','pending_review','verified','needs_attention')),
  add column if not exists claim_verified_at timestamptz,
  add column if not exists claim_verified_by uuid references auth.users(id);
create index if not exists supplier_locations_claim_verification_idx
  on public.supplier_locations(claim_verification_status)
  where claim_verification_status <> 'unverified';