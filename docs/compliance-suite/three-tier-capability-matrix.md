# DMEvia Compliance Suite — Three-Tier Capability Matrix

**Status:** Evidence-based draft; capability inventory completed, tier restrictions not yet changed  
**Date:** 2026-12-20  
**Branch:** `feature/learning-hub-website`

## 1. Confirmed commercial contract

DMEvia has exactly three subscription plans:

- Basic
- Professional
- Enterprise

A customer has **one DMEvia subscription** at a time. Rule Radar, Learning Hub, and future DMEvia capabilities are included within that subscription according to its tier. There are no separate subscriptions, product-specific recurring charges, or separate Learning Hub checkout.

The existing Paddle checkout and webhook are single-item by design and remain so. One recognized Paddle price maps to one tier; that tier determines the customer's full capability set.

## 2. Existing tier definitions — source-backed

The current public Rule Radar pricing page (`rule-radar.html`, lines 1169–1275) advertises the following:

| Capability / offer | Basic — $15/mo | Professional — $29/mo | Enterprise — $45/mo |
|---|---:|---:|---:|
| Basic-tier regulatory alerts | Included | Included (inherits Basic) | Included (inherits lower tiers) |
| Plain-language summaries and official sources | Included | Included | Included |
| Important effective dates | Included | Included | Included |
| Searchable Rule Radar member feed | Included | Included | Included |
| Professional-tier alerts | — | Included | Included |
| Expanded intelligence coverage | — | Included | Included |
| Enterprise-tier alerts | — | — | Included |
| Highest-coverage intelligence feed | — | — | Included |

**Pricing note:** These are the values currently displayed in the repository, not a request to change Paddle prices. Validate live price IDs and amounts before any billing-related change.

## 3. Learning Hub — current entitlement behavior

Evidence from the current `learning-entitlement` implementation and architecture audit:

- Any qualifying **live** Basic, Professional, or Enterprise subscription grants Learning Hub access.
- The current entitlement check requires an eligible subscription status and a future current-period end.
- Administrator/testing access is handled separately.
- The current Learning Hub catalogue is not tier-segmented by course or lesson in the inspected implementation.
- Learning progress, assessment attempts, enrollments, and certificates remain attached to the existing user identity and must not be copied or recreated.

Therefore, the current baseline is:

| Learning Hub capability | Basic | Professional | Enterprise |
|---|---:|---:|---:|
| Learning Hub access | Included | Included | Included |
| Published course catalogue | Current shared access | Current shared access | Current shared access |
| Lessons and learning progress | Current shared access | Current shared access | Current shared access |
| Assessments and completion records | Current shared access | Current shared access | Current shared access |
| Certificates and verification | Current shared access | Current shared access | Current shared access |

“Current shared access” describes the existing implementation; it does not assert that all future Learning Hub features must remain identical across tiers.

## 4. Unified tier matrix — implementation baseline

| DMEvia capability area | Basic | Professional | Enterprise |
|---|---|---|---|
| Rule Radar | Basic coverage | Basic + Professional coverage | Basic + Professional + Enterprise coverage |
| Learning Hub | Included under current shared-access rule | Included under current shared-access rule | Included under current shared-access rule |
| Future Suite capabilities | Not yet assigned | Not yet assigned | Not yet assigned |
| Subscription count | One | One | One |

No new tier restriction should be implemented until the exact commercial feature allocation is documented and approved. In particular, do not infer that Professional or Enterprise should have exclusive course access, assessment limits, certificate privileges, or user-seat limits.

## 5. Single-subscription entitlement resolution

The authorization model must follow this chain:

1. Paddle verifies payment and emits a signed subscription event.
2. The existing webhook validates the signature and maps the single recognized price ID to Basic, Professional, or Enterprise.
3. The existing subscription ledger remains the canonical billing record.
4. One authoritative server-side policy evaluates environment, status, billing period, cancellation/grace rules, and administrator grants.
5. The verified tier resolves to the complete set of included DMEvia capabilities.
6. RLS and server-side endpoints enforce the capability result.
7. The dashboard displays one subscription and the capabilities available under that tier.

Product-scoped entitlement rows may be used as an internal projection for authorization and auditing, but they must all derive from the same subscription. They are not separate contracts, invoices, or recurring charges.

## 6. Non-negotiable implementation constraints

- Do not create separate Paddle products/prices/subscriptions for Learning Hub.
- Do not introduce multi-item checkout or multi-item webhook behavior.
- Do not change current prices or Paddle identifiers during entitlement integration.
- Do not convert sandbox subscription records into live records.
- Do not grant production access from sandbox billing.
- Do not delete or remap customer identities, subscriptions, enrollments, progress, attempts, or certificates.
- Do not implement new tier-based Learning Hub restrictions without an approved capability specification.
- Keep administrator/testing grants separate from paid subscription entitlements.
- Preserve rollback to existing Rule Radar and Learning Hub access checks until parity is demonstrated.

## 7. Known technical parity issue to resolve

The existing Rule Radar content RLS policy checks live environment and active/trialing status but does not enforce `current_period_end`. Learning Hub checks the period end. The unified policy must close this mismatch without prematurely changing production access.

The shared policy must explicitly define:

- active and trialing subscriptions;
- expired billing periods;
- cancellation at period end;
- past-due and any grace period;
- paused subscriptions;
- sandbox isolation;
- administrator/testing access;
- duplicate and out-of-order webhook events.

## 8. Remaining work before implementation

1. Inventory every current Rule Radar and Learning Hub capability and its enforcement point.
2. Confirm all three live/sandbox Paddle price mappings without exposing secrets.
3. Design the authoritative single-subscription tier resolver in shadow mode.
4. Compare shadow decisions against existing RLS, RPC, Edge Function, and dashboard decisions.
5. Resolve period-end and status-policy differences.
6. Add automated tests for all three tiers and subscription lifecycle states.
7. Only then prepare a narrowly scoped, reversible production migration.

## 9. Current UX debt discovered

The customer dashboard currently contains stale text claiming Rule Radar member/subscription features are still being developed. Rule Radar is a live paid service. Correct this copy during the Suite dashboard UX pass, without changing billing or access logic in the same edit.


## 10. Verified Paddle price mapping and checkout control audit

The deployed production Edge Functions were inspected read-only:

- `create-paddle-checkout` version 19
- `paddle-webhook` version 25
- `learning-entitlement` version 3

The checkout and webhook functions agree on one price ID per tier in each environment:

| Tier | Sandbox price ID | Live price ID |
|---|---|---|
| Basic | `pri_01m84akj4bhphgvkwh0xrkfhkv` | `pri_01m9rf6q3fx292e1cd13ngvnwj` |
| Professional | `pri_01m84apjygw7vg9sa674mdg3nd` | `pri_01m9rf90em07zmra7d30t4hyfx` |
| Enterprise | `pri_01m84atd90ddwcxhccexmcnyvd` | `pri_01m9rfas3dh5njezeajbk72mr4` |

These are identifiers, not credentials. The live Rule Radar pricing page uses the same live IDs. The webhook rejects subscription events with anything other than one item and rejects unrecognized prices.

**Important implementation gap:** the current checkout function validates the requested tier and rate-limits attempts, but the inspected code does not check whether the authenticated user already has an existing subscription before creating a new Paddle transaction. Therefore the business invariant “one subscription per customer” is not yet enforced at checkout. The current production database snapshot contains three active Sandbox Basic subscription rows belonging to one distinct user, and zero Live subscription rows. These Sandbox records must not be converted or deleted as part of this work.

Before changing checkout, design a safe server-side guard that:
- checks for an existing non-terminal subscription for the authenticated user in the configured Paddle environment;
- prevents accidental duplicate subscriptions while allowing an explicitly supported plan-change path;
- handles concurrent checkout requests safely (a simple read-before-create check alone is race-prone);
- never blocks a legitimate customer solely because of unrelated Sandbox records while operating in Live, or vice versa;
- leaves webhook idempotency and subscription event ordering intact.

No checkout, webhook, price, or production database behavior was changed during this audit.

## 11. Verified current access-policy behavior

The live database RLS policies were inspected:

- `rule_radar_content` SELECT uses `minimum_plan` to gate Basic / Professional / Enterprise content, with higher tiers inheriting lower-tier content.
- The Rule Radar policy checks Live environment and active/trialing status, but does not check `current_period_end`.
- `learning_courses` SELECT permits published courses when `has_active_learning_entitlement()` returns true, or when the user is an administrator.
- The Learning Hub entitlement function accepts all three plan names and checks Live environment, active/trialing status, and a future `current_period_end`.

This confirms the current model: Rule Radar has tier-differentiated content; Learning Hub currently grants the shared catalogue to all three eligible tiers. The period-end mismatch must be resolved in shadow mode before switching authorization behavior.


### Additional database invariant finding

The `subscriptions` table currently has a unique index on `paddle_subscription_id`, but no unique constraint limiting one non-terminal subscription per `user_id` and Paddle environment. The existing `claim_paddle_checkout_attempt` RPC takes a per-user advisory transaction lock, but that lock only protects the rate-limit counter transaction; it does not remain held while the Edge Function calls Paddle. It therefore does not by itself guarantee one subscription per customer under concurrent requests.

A future guard must use an atomic reservation/checkout-intent design or another transactionally safe approach. It must account for Paddle checkout completion and abandonment, webhook confirmation, environment separation, and legitimate tier changes. Do not add a simplistic unique index over subscription rows: historical terminal records and the Paddle event ledger must remain preserved.


### Read-only parity simulation

A read-only SQL simulation of the current policy predicates was run against representative synthetic states (no production rows were changed):

| Simulated subscription state | Current Rule Radar Basic-content predicate | Current Learning Hub predicate |
|---|---:|---:|
| Live active, future period | Allow | Allow |
| Live trialing, future period | Allow | Allow |
| Live active, expired period | **Allow** | Deny |
| Live trialing, expired period | **Allow** | Deny |
| Sandbox active, future period | Deny | Deny |
| Live past_due, future period | Deny | Deny |
| Live paused, future period | Deny | Deny |

This confirms a real authorization mismatch: Rule Radar can continue to expose content to an active/trialing subscription after its billing period has expired, while Learning Hub denies access. The shared policy must deny expired periods consistently unless a deliberately specified cancellation/grace rule applies. This is a release blocker for access-policy cutover, not a reason to change the current production RLS policy immediately.


## 12. Current published content inventory by tier

A read-only production aggregate found:

- Rule Radar: 6 content records total, 4 published; all 6 records currently have `minimum_plan = Basic`.
- Learning Hub: 4 courses, all 4 currently published.

Implications:
- The Rule Radar database currently has no Professional-only or Enterprise-only content records, even though the public pricing page advertises those higher-tier alert levels and broader coverage.
- Higher tiers currently inherit all published Basic-tier Rule Radar content through the RLS rank comparison.
- The Learning Hub course catalogue is currently shared across all eligible tiers; no course-level tier restriction was identified in the inspected schema/policy.
- Do not manufacture Professional/Enterprise content or impose Learning Hub restrictions to make the matrix appear differentiated. The business/content roadmap must supply the actual higher-tier content and any future education-tier differences.

This is a content/catalogue completeness item, distinct from billing and entitlement correctness.


## 13. Repository release-branch reconciliation finding

A GitHub compare of `main` and `feature/learning-hub-website` returned:

- Feature branch is **45 commits ahead** of `main`.
- Feature branch is **143 commits behind** `main`.
- The histories have diverged; this is not a simple fast-forward.
- The feature branch contains the Learning Hub release and Compliance Suite work, while the default `main` dashboard still contains stale Rule Radar development messaging.

**Release safety decision:** Do not merge `main` into the production feature branch, merge the feature branch into `main`, or open a broad release PR until the 143-commit divergence is understood. A blind merge could overwrite newer main work or unintentionally deploy unrelated features. The production branch remains the working branch for this phase; all release integration should use a reviewed, scoped reconciliation plan.
