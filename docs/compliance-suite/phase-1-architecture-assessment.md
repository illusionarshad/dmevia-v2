# DMEvia Compliance Suite — Phase 1 Architecture Assessment

**Date:** 2026-12-20  
**Repository:** `illusionarshad/dmevia-v2`  
**Audited branch:** `feature/learning-hub-website`  
**Supabase project:** `bqdixzojehjsrjjasudd` (`dmevia-production`)  
**Scope:** Read-only inventory and architecture recommendations. No production schema, billing, authentication, or customer data was changed.

## 1. Executive assessment

DMEvia already has the beginnings of a shared customer platform:

- One Supabase project and Supabase Auth identity system.
- A shared `profiles` table keyed to the authenticated user.
- A customer account page and dashboard.
- Rule Radar subscriptions stored in `public.subscriptions`.
- Learning Hub enrollment, progress, assessment, and certificate records keyed to the same user UUID.
- Dashboard navigation already links to both Rule Radar and Learning Hub.

The Suite should therefore be an **incremental product/entitlement integration**, not a replacement account system or a wholesale platform migration.

The main architectural gap is that the subscription model is currently **plan-centric, not product-centric**. The current subscription record identifies a plan (Basic / Professional / Enterprise), Paddle IDs, status and billing period, but has no explicit product/service identifier. Learning Hub currently derives access from any qualifying live subscription in this same table. That is not a safe long-term basis for independently packaging, granting, or combining Rule Radar and Learning Hub access.

## 2. Existing production inventory

### Identity and account
- `public.profiles`: 6 rows; RLS enabled. Profile primary identity is the Supabase user UUID.
- `account.html`: Supabase sign-up/sign-in and password recovery. Its copy still describes a customer portal oriented around Rule Radar.
- `dashboard.html`: authenticated customer dashboard. It reads the signed-in user's own subscription rows and Learning Hub learning data.
- Both product experiences use the same Supabase project URL and publishable key. No second identity provider was found in the inspected pages.

### Billing
- `public.subscriptions`: 3 rows across 1 user in the read-only count query; RLS enabled.
- Existing fields include `user_id`, Paddle customer/subscription/product/price IDs, `plan_name`, `subscription_status`, current billing period, scheduled change, event ordering metadata and `paddle_environment`.
- `public.paddle_webhook_events`: 11 rows; RLS enabled.
- `public.paddle_checkout_attempts`: 6 rows; RLS enabled.
- `create-paddle-checkout` Edge Function v19 creates Paddle transactions using the current Basic / Professional / Enterprise price map and adds the Supabase user UUID to Paddle custom data.
- `paddle-webhook` Edge Function v25 validates Paddle signatures, resolves the user, and calls the atomic `process_paddle_subscription_event` RPC. It enforces a single subscription item and maps recognized Paddle price IDs to the three plan names.
- Sandbox and live Paddle price IDs are explicitly separated in the checkout and webhook functions.

### Rule Radar
- `public.rule_radar_content`: 6 rows; RLS enabled.
- `rule-radar-member.html` checks for a live active/trialing subscription before displaying the member feed.
- `rule-radar-admin.html` uses the `dmevia_admins` table for administrator authorization.
- Rule Radar is an existing paid production service. Its checkout, webhook, subscription and member-access paths must remain operational throughout Suite work.

### Learning Hub
- 4 published courses, 24 lessons, 24 assessments, 120 questions and 82 lesson-source references.
- `public.learning_enrollments`: 4 rows / 1 user.
- `public.learning_progress`: 24 rows / 1 user.
- `public.learning_assessment_attempts`: 31 rows / 1 user in the count query.
- `public.learning_certificates`: 4 rows / 1 user.
- Private answer keys and QA/revision data are held in private-schema tables.
- `learning-hub.html` invokes `learning-entitlement`, then uses the authenticated user to read course, lesson, progress and certificate data.
- `learning-entitlement` currently grants access when the user has any live Basic / Professional / Enterprise subscription with active/trialing status and a future current-period end, or is an administrator.
- Learning enrollment, progress, assessment attempts and certificates are already keyed to the same Supabase user UUID; they should not be re-created or remapped as part of the Suite launch.

### Existing customer dashboard
- `dashboard.html` already has Rule Radar subscription and Learning Hub progress sections and links to both products.
- It reads subscriptions filtered to the authenticated user and live Paddle environment.
- It also reads published courses, lesson counts, progress and certificates.
- One stale dashboard text fragment still says Rule Radar member/subscription features are being developed. This conflicts with the live product and should be corrected during the dashboard UX phase, not mixed into the billing foundation work.

## 3. Core architecture findings and risks

### Finding A — Shared identity already exists
**Implication:** Keep Supabase Auth as the single identity source. Do not introduce a second login system, duplicate user table, or forced account migration.

### Finding B — Billing records lack product identity
The subscription schema has Paddle product/price IDs and plan name but no normalized DMEvia product key. Learning Hub's current entitlement function treats a qualifying subscription as Learning Hub access.

**Risk:** Future separate products, add-ons, bundles, or product-specific cancellations cannot be expressed cleanly or audited consistently using plan name alone.

**Recommendation:** Introduce a normalized product catalogue and entitlement layer in a backwards-compatible manner. Do not rewrite existing subscription rows or Paddle price mappings until the legacy Rule Radar mapping and all current paid customer entitlements have been explicitly reconciled.

### Finding C — Paddle integration is currently single-item
The webhook rejects subscription events unless exactly one subscription item is present. Checkout creates one item for one selected plan.

**Risk:** A future combined Suite subscription or multi-product basket cannot be enabled by merely adding another plan label. The webhook, checkout, product mapping, and entitlement logic would all need a deliberate, tested extension.

**Recommendation:** Keep the current one-item flow unchanged during discovery. Design the future product catalogue and billing contract first. Any multi-item support must validate every item, map each Paddle price to an approved DMEvia product/plan, and process the subscription event atomically.

### Finding D — Learning records are valuable customer state
Enrollments, progress, assessment attempts and certificates are established production data.

**Risk:** Re-enrollment, identity remapping, or course republishing during account integration could damage learner continuity.

**Recommendation:** Preserve all existing user UUIDs and learning rows. Suite dashboard reads should be additive and read-only initially.

### Finding E — Current subscription rows are sandbox-only

A grouped production query found 3 subscription rows, all `sandbox` / `Basic` / `active`, sharing one Paddle price and one Paddle product. The query returned **zero live-environment subscription rows**.

**Risk:** This conflicts with the intended live paid Rule Radar operating model and with both product experiences, which require live-environment subscriptions for customer entitlement. It may mean the current database contains test records only, or that live customer billing records are held elsewhere / have not yet synchronized. The read-only database evidence alone cannot determine which explanation is correct.

**Required blocker resolution:** Before any entitlement design or migration, reconcile the live Paddle account's subscription inventory against `public.subscriptions` and the configured webhook destination. Do not convert sandbox records into live records, and do not change the current environment filter to make sandbox subscriptions grant production access.

### Finding F — Access rules are not fully consistent

- Rule Radar's `rule_radar_content` SELECT RLS policy grants access based on a live active/trialing subscription and plan rank, but does not check `current_period_end`.
- Learning Hub's `has_active_learning_entitlement()` checks live environment, plan, active/trialing status **and** that `current_period_end > now()`.
- The `learning-entitlement` Edge Function independently checks the same period-end condition and permits administrator testing access.
- The dashboard subscription display has its own status selection/display logic.

**Risk:** A subscription whose period end has passed could be treated differently by Rule Radar RLS, Learning Hub, and dashboard surfaces. The access contract needs one authoritative, server-side definition with explicit grace-period and cancellation semantics.

### Finding G — Existing dashboard is a useful integration shell
The current dashboard already aggregates Rule Radar subscription status and Learning Hub progress.

**Recommendation:** Evolve it into the Suite home after the entitlement model is specified. Avoid building a second dashboard or duplicating account settings.

## 4. Recommended target architecture

### Identity
- Supabase Auth remains the sole user identity provider.
- `profiles.id` remains the profile key and matches `auth.users.id`.
- Existing user UUIDs remain stable.

### Product catalogue
Create a normalized catalogue for DMEvia products, initially:
- `rule_radar`
- `learning_hub`

The catalogue should be independent of Paddle price IDs. Product plans and Paddle price mappings should be separate records so pricing changes do not redefine product identity.

### Entitlements
Create a server-authoritative entitlement layer that answers, for a user:
- Which DMEvia products are available?
- Which capabilities are included in Basic, Professional, and Enterprise?
- Which non-paid administrator/testing grants are explicitly permitted and how are they audited?
- When does the grant start/end?
- What is the current state (active, grace/past-due policy, expired, revoked)?

Entitlements must be derived from verified billing state or explicit, audited administrative grants. Browser code must not decide access from plan labels alone.

### Billing
- Paddle remains the payment processor.
- The existing webhook event ledger, signature validation, event ordering and atomic processing remain the billing authority.
- Add explicit mapping between Paddle price IDs and DMEvia product + plan.
- Preserve the current Rule Radar price mappings and customer/subscription IDs.
- Design product-specific subscriptions and Suite bundles without assuming the current single-item webhook can process them.

### Experience
- One account page and one authenticated session.
- One Suite dashboard with product cards for Rule Radar and Learning Hub.
- Product-specific access states and clear calls to action.
- One subscription center showing billing records and product entitlements separately.
- Learning Hub progress, attempts and certificates remain in place.
- Rule Radar member feed remains in place.
- Shared navigation and profile settings should be introduced without changing product URLs until redirects and deep links are tested.

## 5. Phased implementation plan

### Phase 1A — Complete discovery (next)
1. Inspect full RLS policies and grants for profiles, subscriptions, Paddle ledger, learning tables and admin tables.
2. Inspect definitions and grants for `process_paddle_subscription_event`, checkout rate-limit RPC, and learning entitlement/enrollment RPCs.
3. Inspect all frontend account/dashboard authentication and sign-out/session handling.
4. Verify the production Paddle environment configuration without exposing secrets.
5. Reconcile every current live subscription to its existing product/price and entitlement effect (report counts/IDs only where safe; never expose customer secrets).
6. Record rollback constraints and test cases.

### Phase 1B — Architecture contract
1. Specify product catalogue, product plans and Paddle price mapping.
2. Specify entitlement states and access rules per product.
3. Specify how existing Rule Radar subscriptions backfill to `rule_radar`.
4. Specify Learning Hub access policy and whether it is bundled or independently sold. Do not silently change current customer access.
5. Specify one-item versus multi-item Paddle subscription support.
6. Define migration, rollback, idempotency and reconciliation tests.

### Phase 1C — Non-disruptive foundation
1. Add schema only after the architecture contract is reviewed.
2. Backfill product mappings without altering Paddle records.
3. Run shadow entitlement calculations and compare them with current Rule Radar and Learning Hub access decisions.
4. Add automated parity tests and monitor mismatches.
5. Switch one product at a time only after parity is demonstrated.

### Phase 1D — Suite experience
1. Refine the existing dashboard into the Suite home.
2. Add product cards and product-specific access states.
3. Add subscription center and account settings.
4. Validate existing subscribers, learners, progress, assessments and certificates end-to-end.
5. Roll out gradually with a rollback path.

### Later — 3D website
Only after the Suite is stable, redesign the public marketing site with progressive enhancement. Keep account, checkout, dashboard, learning and member interfaces fast, accessible and usable without 3D effects.

## 6. Non-negotiable safeguards

- No deletion or recreation of existing users, subscriptions, enrollments, progress, attempts or certificates.
- No change to live Paddle prices, products, webhook secrets or webhook endpoint during discovery.
- No production billing or entitlement cutover before shadow parity passes.
- No service-role key or Paddle secret in browser code, Git history, reports or logs.
- All authorization decisions remain server-side and RLS-protected.
- All schema/function changes require migration review, security review, automated tests and post-change verification.
- Keep Rule Radar operational if Learning Hub or Suite work is rolled back.

## 7. Phase 1A exit criteria

Discovery is complete only when:
- All relevant RLS policies, grants and privileged RPCs are understood.
- The live Paddle account's subscription inventory is reconciled against the database; the current database query shows sandbox-only rows.\n- Every live subscription price is mapped to its current Rule Radar product/plan.
- Existing Rule Radar and Learning Hub access decisions are documented with testable rules.
- Paddle event ordering, retries, idempotency and failure handling are documented.
- A backwards-compatible target schema and migration/rollback design are ready.

**Current decision:** Proceed with read-only discovery and architecture specification. No production schema or billing changes are authorized by this assessment.


## 8. Additional security and access-control observations

- RLS is enabled on the inspected customer-facing tables.
- Profiles, subscriptions, enrollments, progress, assessment attempts and certificates have authenticated-user ownership SELECT policies.
- Learning course visibility is protected by the `has_active_learning_entitlement()` database function or an administrator check.
- Rule Radar content visibility is protected by its subscriber/admin RLS policy; administrator write policies call the private admin helper.
- The Paddle webhook RPC is SECURITY DEFINER and has a fixed `pg_catalog, public` search path. It performs event deduplication, subscription ownership/environment/customer checks, event ordering and atomic subscription upsert.
- Checkout rate limiting is performed by a SECURITY DEFINER RPC using an advisory transaction lock and a per-user attempt ledger.
- The assessment-key RPC is service-role restricted. The certificate verification RPC returns a deliberately limited public verification projection.

These controls should be retained and re-audited as part of any future schema/function change. A complete role-grant audit is still required; RLS policy inspection alone does not prove that table/function grants are correct.

## 9. Open blockers before schema design

1. **Live billing reconciliation:** production database contains only sandbox subscription rows in the current snapshot. Verify live Paddle subscription inventory and webhook routing.
2. **Entitlement parity:** define and test consistent expiration, cancellation, past-due and grace-period rules across Rule Radar RLS, Learning Hub RPC/Edge Function and dashboard.
3. **Tier capability mapping:** confirm exact feature differences across Basic, Professional, and Enterprise. The single-subscription model and inclusion of Learning Hub within the three tiers are confirmed.
4. **Complete grant review:** inspect table grants, function EXECUTE grants, and all relevant private-schema boundaries before drafting migrations.
