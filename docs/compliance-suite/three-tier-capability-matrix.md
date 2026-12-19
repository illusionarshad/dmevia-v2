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
