# DMEvia Compliance Suite — Architecture Decision Record

**Status:** Proposed; Live billing inventory reconciled as empty in Paddle and Supabase; implementation gated by tier-to-capability and subscription-lifecycle policy validation  
**Date:** 2026-12-20

## Decision 1 — Preserve the existing identity boundary

Supabase Auth remains the only customer identity provider. The existing `auth.users.id` / `public.profiles.id` UUID is the durable customer key for Rule Radar, Learning Hub, billing linkage, and Suite preferences.

No account merge, duplicate profile, alternate auth provider, or UUID migration is planned.

## Decision 2 — One global subscription tier drives all Suite capabilities

The commercial model has exactly three global tiers: `Basic`, `Professional`, and `Enterprise`. A customer has one DMEvia subscription. Rule Radar, Learning Hub, and future Suite areas are capability groups included within that tier; they are not independently subscribed products.

The target domain model separates:

1. **Capability area** — stable DMEvia area key, initially `rule_radar` and `learning_hub`.
2. **Subscription tier** — one global Basic / Professional / Enterprise tier, not a product-specific plan.
3. **Tier capability mapping** — the capabilities included in each global tier.
4. **Billing price mapping** — Paddle environment + price ID mapped to exactly one global tier.
5. **Entitlement projection** — server-authoritative user access derived from the one verified subscription and tier capability mapping, with source, state, validity interval, and audit metadata.

A Paddle price ID must not itself become the tier identity. The tier key must remain stable if a price changes. Product-scoped capability projections are allowed internally, but they must derive from the same subscription and must never create separate commercial subscriptions.

## Decision 3 — Maintain the existing Paddle subscription ledger

`public.subscriptions` remains the canonical record of Paddle subscription state while the product model is introduced. Existing event IDs, event ordering, ownership checks, environment checks, customer IDs and Paddle subscription IDs remain intact.

Do not replace the webhook event ledger or weaken signature validation. Do not backfill product entitlements from sandbox rows into production access.

The existing single-item checkout/webhook contract is the intended model. Do not add multi-item subscription support; one recognized Paddle price selects one global tier.

## Decision 4 — Centralize access policy, not product data

The Suite should centralize entitlement decisions while keeping product content and operational data in their current domains:
- Rule Radar content remains in `rule_radar_content`.
- Learning courses, lessons, progress, assessment attempts and certificates remain in their current tables.
- The Suite dashboard aggregates safe summaries; it does not copy or own learner records or regulatory content.

All customer access decisions must be enforced server-side and by RLS where direct table access is possible.

## Proposed logical schema (not yet applied)

### `public.dmevia_capability_areas`
- `area_key` — primary key, stable text key such as `rule_radar` or `learning_hub`
- `display_name`
- `description`
- `is_available`
- `created_at`, `updated_at`

### `public.dmevia_subscription_tiers`
- `tier_key` — primary key; exactly `Basic`, `Professional`, `Enterprise` (or normalized stable keys)
- `display_name`
- `is_available`
- `created_at`, `updated_at`

### `public.dmevia_capabilities`
- `capability_key` — primary key, stable capability identifier
- `area_key` — FK to capability area
- `display_name`
- `description`
- `is_available`

### `public.dmevia_tier_capabilities`
- `tier_key` — FK to global subscription tier
- `capability_key` — FK to capability
- `created_at`
- Composite primary key `(tier_key, capability_key)`

This is the authoritative tier-to-capability matrix. It must represent inheritance explicitly or use a validated resolver that expands lower-tier capabilities for higher tiers. Do not create separate Basic/Professional/Enterprise plans per product.

### `private.dmevia_billing_price_map`
- `id`
- `paddle_environment` — sandbox/live
- `paddle_price_id`
- `tier_key` — FK to the one global subscription tier
- `is_active`
- effective dates and audit timestamps
- Unique `(paddle_environment, paddle_price_id)`

This mapping belongs in the private schema; no browser role should read or edit Paddle price mappings. Each environment must map exactly one Paddle price per tier.

### Optional `public.dmevia_entitlements` projection
- `id`
- `user_id` — FK to auth user
- `area_key` and/or `capability_key`
- `tier_key`
- `source_type` — subscription, administrator_grant, or explicitly approved trial
- `source_reference` — existing subscription ID or audited grant reference
- `status` — active, grace, expired, revoked
- `valid_from`, `valid_until`
- `created_at`, `updated_at`

This is a derived authorization projection, not a billing ledger. All subscription-derived rows for a user must reference the same canonical subscription. No separate product subscription, bundle purchase, or product-specific recurring charge is permitted by the current commercial model.

Customer read access should be limited to the user's own entitlement projection. Writes must be service-role-only or performed by narrowly scoped audited RPCs. No client-supplied entitlement creation.

### Optional later tables
- `dmevia_entitlement_events` — append-only grant/revoke/reconciliation audit trail.
- `dmevia_suite_preferences` — non-sensitive dashboard preferences only; not required for initial release.

The final physical schema may differ after validating FK conventions, current indexes, grants and the capability matrix. No SQL migration is authorized by this proposal.

## Backwards-compatible rollout

1. Add capability-area, global-tier, tier-capability, and private price-mapping tables with restrictive grants.
2. Populate exactly three global subscription tiers and the evidence-backed capability matrix.
3. Map each known Paddle price in both environments to exactly one global tier.
4. Add entitlement calculation in shadow mode. It must not grant or revoke access.
5. Compare shadow decisions against current Rule Radar RLS and Learning Hub Edge Function/RPC decisions for representative users and all subscription states.
6. Resolve differences, including expired periods and past-due/cancelled subscriptions.
7. Backfill entitlements only from verified source records, never from sandbox to live.
8. Switch Learning Hub and Rule Radar access checks individually after parity tests pass.
9. Keep rollback to the existing access checks until stable.

## Access-policy parity requirements

One shared policy must define:
- environment isolation (only live Paddle billing can grant production access);
- eligible subscription statuses;
- current-period expiration;
- scheduled cancellation semantics;
- past-due grace period (explicitly configured, not inferred);
- paused and cancelled subscription behavior;
- administrator/testing grants and their audit labels;
- capability grants derived from the single global tier;
- revocation and expiry timing.

**Known current mismatch:** Rule Radar content RLS checks live environment and active/trialing status but does not enforce `current_period_end`. Learning Hub checks the period end in both its SQL entitlement function and Edge Function. This must be resolved before access checks are consolidated.

## Required automated test matrix

| Scenario | Rule Radar | Learning Hub | Expected |
|---|---|---|---|
| Live active, period in future, recognized tier | Tier capability mapping | Tier capability mapping | Access to capabilities included in that tier |
| Live trialing, period in future, recognized tier | Tier capability mapping | Tier capability mapping | Access to capabilities included in that tier |
| Live active, period expired | Deny | Deny | No access |
| Live past_due | Explicit grace policy | Explicit grace policy | Same documented outcome |
| Live paused | Deny unless explicit policy | Deny unless explicit policy | No accidental access |
| Live canceled, period still valid | Honor valid-through policy | Honor valid-through policy | Defined end-of-period behavior |
| Sandbox active | Deny | Deny | Never production access |
| Unknown Paddle price | No entitlement | No entitlement | Alert/reconciliation queue |
| Duplicate webhook event | No duplicate grant | No duplicate grant | Idempotent |
| Older webhook event | No stale overwrite | No stale overwrite | Event ordering preserved |
| Ownership/customer mismatch | Reject | Reject | No entitlement mutation |
| Admin test grant | Explicit audited grant | Explicit audited grant | Never masquerades as paid |
| User A requests User B entitlement | Deny | Deny | RLS / server authorization |
| Learning progress/certificate | Preserve | Preserve | Existing learner state unchanged |

## Confirmed commercial packaging decision

DMEvia has confirmed that there are exactly three subscription plans: **Basic, Professional, and Enterprise**. There will be **one subscription per customer**, not separate subscriptions for Rule Radar and Learning Hub. All DMEvia product capabilities are packaged into those three tiers, with access determined by the customer's tier.

Implementation implications:
- Rule Radar and Learning Hub are product areas/capability sets within the same tiered subscription model, not separately purchasable subscription products.
- Do not create separate Learning Hub subscriptions, checkout flows, Paddle products, or recurring charges.
- Define a single global capability matrix mapping Basic, Professional, and Enterprise to all included Rule Radar, Learning Hub, and future Suite capabilities; do not create product-specific subscription plans.
- Preserve the existing Paddle subscription ledger and current plan identifiers; do not change prices or customer billing as part of the entitlement integration.
- The entitlement model may retain product-scoped access projections internally, but each projection must derive from the one customer subscription and the approved tier capability matrix. It must never imply a second subscription.
- Confirm exact capability differences between the three tiers from the current commercial offer before implementing tier-specific restrictions; do not invent feature limits.

This decision supersedes the earlier open packaging alternatives. The remaining implementation input is the exact Basic / Professional / Enterprise capability matrix, not whether products are sold separately.

## Security notes

- Keep `private.dmevia_billing_price_map` inaccessible to anon/authenticated roles.
- Expose only the minimum user-owned entitlement projection needed by the dashboard.
- Keep Paddle API keys and webhook secrets in server-side secrets only.
- Keep webhook RPCs service-role-only.
- Keep assessment keys private and certificate verification limited to token-based public verification.
- Supabase currently flags the public certificate verification SECURITY DEFINER function because it is anon-callable. This is intentional in the current design, but its output must remain limited and its token must remain unguessable. Reassess before changing.
- Supabase also reports leaked-password protection disabled; enablement depends on the current Supabase plan/settings and should be addressed separately.

## Release gates

No production cutover until:
- live Paddle subscriptions are reconciled with database rows;
- the global tier-to-capability matrix is approved;
- price mapping coverage is complete for both environments;
- access-policy parity is demonstrated;
- RLS and function grants are reviewed;
- rollback and monitoring are ready.
