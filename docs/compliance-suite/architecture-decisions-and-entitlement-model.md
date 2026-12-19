# DMEvia Compliance Suite — Architecture Decision Record

**Status:** Proposed; implementation gated by billing reconciliation and tier-to-capability mapping  
**Date:** 2026-12-20

## Decision 1 — Preserve the existing identity boundary

Supabase Auth remains the only customer identity provider. The existing `auth.users.id` / `public.profiles.id` UUID is the durable customer key for Rule Radar, Learning Hub, billing linkage, and Suite preferences.

No account merge, duplicate profile, alternate auth provider, or UUID migration is planned.

## Decision 2 — Separate product identity, commercial plans, Paddle prices, and access grants

The target domain model separates four concepts:

1. **Product** — stable DMEvia service key, initially `rule_radar` and `learning_hub`.
2. **Product plan** — tier and capability definition belonging to one product.
3. **Billing price mapping** — Paddle environment + price ID mapped to one approved product plan.
4. **Entitlement** — server-authoritative access grant for one user and one product, with source, state, validity interval, and audit metadata.

A Paddle price ID must not itself become the product identity. The product key must remain stable if a price changes.

## Decision 3 — Maintain the existing Paddle subscription ledger

`public.subscriptions` remains the canonical record of Paddle subscription state while the product model is introduced. Existing event IDs, event ordering, ownership checks, environment checks, customer IDs and Paddle subscription IDs remain intact.

Do not replace the webhook event ledger or weaken signature validation. Do not backfill product entitlements from sandbox rows into production access.

Any later multi-item support must be explicitly engineered across checkout, webhook validation, event RPC, product-price mapping and entitlement reconciliation. Current webhook intentionally accepts exactly one subscription item.

## Decision 4 — Centralize access policy, not product data

The Suite should centralize entitlement decisions while keeping product content and operational data in their current domains:
- Rule Radar content remains in `rule_radar_content`.
- Learning courses, lessons, progress, assessment attempts and certificates remain in their current tables.
- The Suite dashboard aggregates safe summaries; it does not copy or own learner records or regulatory content.

All customer access decisions must be enforced server-side and by RLS where direct table access is possible.

## Proposed logical schema (not yet applied)

### `public.dmevia_products`
- `product_key` — primary key, stable text key
- `display_name`
- `description`
- `is_available`
- `created_at`, `updated_at`

### `public.dmevia_product_plans`
- `id` — UUID primary key
- `product_key` — FK to product
- `plan_key` — stable plan key scoped to product
- `display_name`
- `entitlement_policy` — constrained JSONB or normalized capability rows (final choice after capability inventory)
- `is_available`
- Unique `(product_key, plan_key)`

### `private.dmevia_billing_price_map`
- `id`
- `paddle_environment` — sandbox/live
- `paddle_price_id`
- `product_plan_id`
- `is_active`
- effective dates and audit timestamps
- Unique `(paddle_environment, paddle_price_id)`

This mapping belongs in the private schema; no browser role should read or edit Paddle price mappings.

### `public.dmevia_entitlements`
- `id`
- `user_id` — FK to auth user
- `product_key`
- `product_plan_id`
- `source_type` — subscription, bundle, administrator_grant, trial
- `source_reference` — internal subscription/grant reference
- `status` — active, grace, expired, revoked
- `valid_from`, `valid_until`
- `created_at`, `updated_at`
- Unique source reference/product combination as appropriate for the final model

Customer read access should be limited to the user's own entitlements. Writes must be service-role-only or performed by narrowly scoped audited RPCs. No client-supplied entitlement creation.

### Optional later tables
- `dmevia_entitlement_events` — append-only grant/revoke/reconciliation audit trail.
- `dmevia_suite_preferences` — non-sensitive dashboard preferences only; not required for initial release.

The final physical schema may differ after validating FK conventions, current indexes, grants and product capability rules. No SQL migration is authorized by this proposal.

## Backwards-compatible rollout

1. Add product catalogue and price mapping tables with restrictive grants.
2. Populate stable product and plan catalogue records.
3. Map each known Paddle price in both environments; verify all current price IDs and their intended product.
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
- bundle and product-specific grants;
- revocation and expiry timing.

**Known current mismatch:** Rule Radar content RLS checks live environment and active/trialing status but does not enforce `current_period_end`. Learning Hub checks the period end in both its SQL entitlement function and Edge Function. This must be resolved before access checks are consolidated.

## Required automated test matrix

| Scenario | Rule Radar | Learning Hub | Expected |
|---|---|---|---|
| Live active, period in future, mapped product | Product policy | Product policy | Product-specific access |
| Live trialing, period in future | Product policy | Product policy | Product-specific access |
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
- Define a single authoritative capability matrix mapping Basic, Professional, and Enterprise to the included Rule Radar, Learning Hub, and future Suite capabilities.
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
- the product packaging decision is approved;
- price mapping coverage is complete for both environments;
- access-policy parity is demonstrated;
- RLS and function grants are reviewed;
- rollback and monitoring are ready.
