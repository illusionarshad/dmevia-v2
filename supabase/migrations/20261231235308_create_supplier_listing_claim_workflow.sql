-- Supplier listing claims: explicit ownership review, separate from account/NPI approval.
create table if not exists public.supplier_listing_claims (
  id uuid primary key default gen_random_uuid(),
  account_id uuid not null references public.supplier_accounts(id) on delete cascade,
  cms_provider_id bigint not null,
  cms_record jsonb not null check (jsonb_typeof(cms_record) = 'object'),
  claimant_name text not null check (length(btrim(claimant_name)) between 2 and 160),
  claimant_title text not null check (length(btrim(claimant_title)) between 2 and 120),
  business_email text not null check (length(btrim(business_email)) between 5 and 254),
  business_phone text not null check (length(btrim(business_phone)) between 7 and 40),
  authority_basis text not null check (authority_basis in ('owner','officer','employee','authorized_agent')),
  evidence_summary text not null check (length(btrim(evidence_summary)) between 30 and 3000),
  claim_status text not null default 'pending_review'
    check (claim_status in ('pending_review','approved','needs_information','rejected','withdrawn')),
  submitted_by uuid not null references auth.users(id),
  submitted_at timestamptz not null default now(),
  reviewed_by uuid references auth.users(id),
  reviewed_at timestamptz,
  admin_notes text,
  rejection_reason text,
  linked_location_id uuid references public.supplier_locations(id),
  constraint supplier_listing_claims_provider_unique unique (cms_provider_id, id)
);
create unique index if not exists supplier_listing_claims_one_open_per_provider
  on public.supplier_listing_claims(cms_provider_id)
  where claim_status in ('pending_review','approved');
create index if not exists supplier_listing_claims_account_submitted_idx
  on public.supplier_listing_claims(account_id, submitted_at desc);
alter table public.supplier_listing_claims enable row level security;
drop policy if exists "Supplier members and admins can read listing claims" on public.supplier_listing_claims;
create policy "Supplier members and admins can read listing claims"
  on public.supplier_listing_claims for select to authenticated
  using (private.is_supplier_account_member(account_id) or private.is_dmevia_admin());
drop policy if exists "Approved supplier members can submit listing claims" on public.supplier_listing_claims;
create policy "Approved supplier members can submit listing claims"
  on public.supplier_listing_claims for insert to authenticated
  with check (
    submitted_by = (select auth.uid()) and claim_status = 'pending_review'
    and reviewed_by is null and reviewed_at is null
    and private.is_supplier_account_member(account_id)
    and exists (select 1 from public.supplier_accounts sa
      where sa.id = supplier_listing_claims.account_id and sa.account_status = 'approved')
  );