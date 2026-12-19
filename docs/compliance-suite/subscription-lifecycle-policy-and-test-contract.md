# DMEvia Compliance Suite — Subscription Lifecycle Policy and Test Contract

**Status:** Proposed shadow-mode contract; no production policy changes  
**Date:** 2026-12-20  
**Scope:** One customer subscription, one global tier, multiple included capability areas

## 1. Authoritative source

- `public.subscriptions` remains the canonical billing ledger synchronized from signed Paddle webhook events.
- The webhook verifies the Paddle signature, identifies Sandbox versus Live, maps exactly one recognized price ID to Basic / Professional / Enterprise, and calls the atomic subscription-event RPC.
- The entitlement resolver must not trust browser-supplied plan, price, status, user ID, or environment.
- Production access may be derived only from Live subscription records. Sandbox records never grant production access.
- The existing Paddle event ledger, deduplication, subscription ownership checks, and event ordering protections remain intact.

## 2. Proposed paid-access decision

A paid subscription is eligible for the current tier's capabilities only when all are true:

1. The authenticated user owns the subscription row.
2. `paddle_environment = 'live'`.
3. `plan_name` is exactly Basic, Professional, or Enterprise.
4. `subscription_status` is `active` or `trialing`.
5. `current_period_end` is present and later than the current time.
6. The price ID is recognized for the same environment and maps to the same tier as the subscription ledger.
7. The row is not superseded by a later valid subscription state for that same Paddle subscription.

Higher tiers inherit lower-tier Rule Radar capability sets. Learning Hub remains shared across all three tiers until a deliberate capability change is specified.

## 3. Lifecycle handling baseline

| Paddle / billing state | Proposed access result | Rationale |
|---|---|---|
| Live active, period future | Allow tier capabilities | Paid/current |
| Live trialing, period future | Allow tier capabilities | Existing supported trial state |
| Live active/trialing, period missing | Deny and flag for reconciliation | Cannot prove validity window |
| Live active/trialing, period expired | Deny | Close existing Rule Radar / Learning Hub mismatch |
| Live past_due | Deny | No grace period is currently specified |
| Live paused | Deny | Not an active paid state |
| Live canceled | Deny | Subscription has terminated |
| Active/trialing with scheduled cancellation but period future | Allow until valid period end | Scheduled change is not itself a cancellation event |
| Sandbox active/trialing | Deny production access | Environment isolation |
| Unknown price or tier mismatch | Deny and alert | Fail closed |
| Admin/testing grant | Separate explicit audited grant | Never misrepresent as paid subscription |

**Grace-period decision:** No past-due grace period is currently specified in the commercial rules or current access implementation. The safe default for the unified resolver is no grace (deny past_due). If DMEvia wants a grace period, its duration and product behavior must be explicitly approved before implementation.

**Scheduled cancellation:** Keep access only while Paddle still reports the subscription as active/trialing and the current billing period has not ended. Do not infer access from a client-side cancellation flag. Reconcile actual Paddle status and period end.

## 4. Duplicate subscription and plan-change contract

The business rule is one current DMEvia subscription per user per Paddle environment.

- Historical canceled/expired subscription rows remain intact.
- A new checkout must not create a second active subscription.
- A tier change must use a deliberate supported Paddle update path, not an accidental second checkout.
- Checkout reservation must be concurrency-safe across simultaneous browser requests.
- Abandoned checkout reservations must expire and be safely retryable.
- Sandbox and Live records must be isolated.
- Webhook events remain idempotent and authoritative for the final subscription state.
- Do not impose a unique constraint that prevents retention of legitimate historical subscriptions.

The current rate-limit RPC serializes rate-limit counting, but its transaction lock ends before the Edge Function's external Paddle API call. It does not provide a complete one-subscription guarantee.

## 5. Automated test contract

### Authorization tests

| ID | Fixture | Expected |
|---|---|---|
| ENT-001 | Live Basic, active, future period | Basic Rule Radar + Learning Hub |
| ENT-002 | Live Professional, active, future period | Basic + Professional Rule Radar + Learning Hub |
| ENT-003 | Live Enterprise, active, future period | All Rule Radar tiers + Learning Hub |
| ENT-004 | Live trialing, future period | Same capabilities as its tier |
| ENT-005 | Live active, expired period | Deny paid access |
| ENT-006 | Live trialing, expired period | Deny paid access |
| ENT-007 | Live active, null period end | Deny and flag |
| ENT-008 | Sandbox active, future period | Deny production access |
| ENT-009 | Live past_due | Deny (no grace) |
| ENT-010 | Live paused | Deny |
| ENT-011 | Live canceled | Deny |
| ENT-012 | Scheduled cancellation, active, future period | Allow until period end |
| ENT-013 | Unknown Paddle price | Deny and alert |
| ENT-014 | Price ID maps to a different tier than row | Deny and alert |
| ENT-015 | User A requests User B access | Deny |
| ENT-016 | Admin grant | Allow only through separate audited admin path |
| ENT-017 | Admin grant expired/revoked | Deny |
| ENT-018 | Duplicate active subscriptions | Resolve safely and raise reconciliation alert; never union conflicting tiers blindly |

### Webhook integrity tests

- Same event ID delivered twice: one state transition only.
- Older event delivered after newer event: ignore older event.
- Wrong environment for existing Paddle subscription: reject.
- Different user claims existing subscription: reject.
- Different Paddle customer claims existing subscription: reject.
- Unknown price ID: reject without granting access.
- Two-item subscription payload: reject under the existing single-item contract.
- Invalid signature: reject before processing.
- Missing/invalid billing period: preserve ledger event but ensure access resolver fails closed and raises reconciliation signal as appropriate.

### Checkout concurrency tests

- Two simultaneous checkout requests for one user and one environment: at most one active checkout reservation.
- Existing active subscription: no second initial checkout.
- Existing scheduled cancellation: do not start a duplicate subscription.
- Existing terminal subscription: permit a new checkout if policy allows.
- Abandoned reservation after expiry: user can retry.
- Concurrent tier-change request: route through the approved update path or reject safely.
- Sandbox activity does not block a legitimate Live checkout and vice versa.

## 6. Shadow-mode comparison requirements

Before any RLS or Edge Function cutover, run the resolver in read-only shadow mode against representative real subscription rows and synthetic lifecycle fixtures.

For each user and capability, record:
- existing Rule Radar decision;
- existing Learning Hub decision;
- proposed unified decision;
- reason code;
- subscription ID and environment (internal only; never expose in browser logs);
- whether any decision changes.

Release gate:
- no unexplained entitlement differences;
- all known mismatches documented and approved;
- no sandbox-to-live grants;
- tests ENT-001 through ENT-018 and webhook/checkout tests pass;
- rollback to current access checks is ready.

## 7. Explicitly out of scope

- Changing Paddle prices, products, API keys, or webhook configuration.
- Adding multi-item Paddle subscriptions.
- Creating separate Rule Radar or Learning Hub subscriptions.
- Changing Learning Hub tier access.
- Deleting or rewriting customer or learner records.
- Production entitlement cutover.
- Choosing a new past-due grace period without commercial approval.


## 8. Paddle API constraint verified against current official documentation

The current Paddle developer documentation states that the Paddle API does **not** support client-supplied idempotency keys for arbitrary operations. Paddle advises checking whether the entity already exists before retrying a create operation after a timeout/network error.

Official references:
- https://developer.paddle.com/sdks/libraries/ — idempotent and retried requests.
- https://developer.paddle.com/api-reference/transactions/create-transaction/ — create transaction.
- https://developer.paddle.com/api-reference/transactions/get-transaction/ — retrieve transaction by ID.

This changes the duplicate-checkout design: do not invent or send an unsupported idempotency header. Use a DMEvia-owned checkout-intent/reservation record with a stable internal intent UUID, a per-user/environment database lock, explicit pending/creating/created/failed/expired states, and the returned Paddle transaction ID. If the Paddle create call times out after submission, mark the intent as uncertain and reconcile before allowing a retry; do not immediately issue another create call. Where the transaction ID is known, retrieve that transaction from Paddle before deciding whether to resume, expire, or recover the intent.

Paddle automatically creates a related subscription when an automatically-collected transaction is completed. A created draft/ready transaction is therefore not proof that a paid subscription exists. The signed subscription webhook remains the source of truth for the subscription ledger and access grants.

The intent workflow must be designed to recover safely from:
- request timeout before the request reaches Paddle;
- Paddle creates a transaction but the response is lost;
- response arrives but DMEvia fails to persist the transaction ID;
- customer abandons checkout;
- transaction completes and subscription webhook arrives before the browser returns;
- duplicate browser submissions or multiple tabs;
- webhook delivery delay or duplicate delivery.

No Paddle API behavior or production integration was changed during this research.


## 9. Checkout-intent design proposal (not applied)

A private schema table is preferred over overloading the Paddle subscription ledger:

### `private.paddle_checkout_intents`

- `id` UUID primary key — generated by DMEvia and stable for the whole attempt.
- `user_id` UUID — authenticated owner.
- `paddle_environment` — sandbox/live.
- `plan_name` — Basic / Professional / Enterprise.
- `paddle_price_id` — server-resolved from the fixed environment/tier map; never accepted from the browser.
- `state` — `reserved`, `creating`, `uncertain`, `created`, `completed`, `failed`, `expired`.
- `paddle_transaction_id` nullable, unique when present.
- `created_at`, `updated_at`, `expires_at`.
- `last_error_code` nullable, restricted to safe internal classifications; never store API keys or raw payment data.

Required constraints/indexes:
- Unique transaction ID when non-null.
- Index by (user, environment, state, expiry).
- At most one non-expired in-flight intent per user/environment, enforced transactionally by a narrow RPC/advisory lock.
- Strict RLS: no direct anon/authenticated table access; service-role or narrowly scoped RPC only.

### State transitions

- `reserved -> creating`: atomic RPC verifies no current non-terminal subscription and no in-flight intent, then reserves the attempt.
- `creating -> created`: Paddle transaction ID persisted after a successful API response.
- `creating -> uncertain`: timeout/ambiguous transport outcome; block new checkout until reconciliation.
- `uncertain -> created`: transaction discovered/retrieved successfully.
- `uncertain -> failed/expired`: only after authoritative reconciliation establishes no usable transaction was created.
- `created -> completed`: signed subscription webhook links the resulting subscription to the same user/environment; transaction webhook may be used as a supporting signal but not to grant subscription access.
- `reserved/created -> expired`: only when expiry/reconciliation policy permits.
- `failed -> reserved`: a new intent UUID is created for a new user-initiated attempt; never mutate an old intent into a new unrelated transaction.

### Request flow

1. Authenticate the user using the existing Supabase Auth token.
2. Validate requested tier against the fixed allowlist.
3. Resolve the Paddle price ID on the server using configured environment.
4. Call an atomic RPC to reserve the checkout intent; it checks existing subscription state and concurrent intents under the same per-user/environment lock.
5. Persist `creating` before calling Paddle.
6. Call Paddle transaction creation. Do not send unsupported idempotency headers.
7. On a definite success, persist transaction ID and `created`.
8. On an ambiguous timeout, persist `uncertain`; do not blindly retry create.
9. Return only the transaction ID and environment needed by the existing checkout frontend.
10. Signed Paddle webhook remains authoritative for subscription completion; it reconciles the intent to `completed`.

### Verified Paddle correlation path

Paddle's current official documentation confirms:
- `subscription.created` includes `transaction_id`, identifying the completed/billed transaction that created the subscription.
- Custom data supplied on the transaction is automatically copied to the subscription created from it.
- The subscription-created webhook contains the complete subscription entity (except temporary management URLs).

Therefore the checkout intent UUID can be attached as a flat `custom_data.dmevia_checkout_intent_id` value on the transaction. On `subscription.created`, the webhook can correlate using both the Paddle `transaction_id` and the copied intent UUID, then verify user, environment, expected tier/price, transaction ID, and intent state before completing the intent. Do not trust custom_data alone: it is correlation metadata, not authorization. The signed webhook, recognized price mapping, transaction correlation, and ownership checks remain mandatory.

Official references:
- https://developer.paddle.com/webhooks/subscriptions/subscription-created/
- https://developer.paddle.com/build/transactions/custom-data/
- https://developer.paddle.com/webhooks/subscriptions/subscription-updated/

This proposal deliberately does not add a new public endpoint, change current checkout behavior, or apply a production migration.


## 10. Correlation implementation note

The deployed webhook currently passes subscription ID, customer ID, product ID, price ID, plan, status, billing period, and scheduled change into the database event RPC. It does not currently pass the subscription-created `transaction_id` or validate a DMEvia checkout-intent identifier from Paddle custom data. Implementing the intent design will therefore require a carefully versioned webhook/RPC extension and tests for legacy events that have no intent identifier. Existing webhook processing must continue to accept legitimate lifecycle updates for subscriptions created before checkout intents are introduced.


## 11. Current subscription-ledger snapshot

A read-only aggregate of the production `public.subscriptions` table found:

- 3 subscription rows total.
- All 3 are Sandbox / Basic / active.
- All 3 have a future current-period end.
- All 3 belong to one distinct DMEvia user.
- There are 3 distinct Paddle subscription IDs.
- There are zero Live subscription rows.

This means the one-subscription business invariant is already violated in the Sandbox data for one account, although these records do not grant production access. Do not cancel, delete, merge, or rewrite them automatically: they may be intentional checkout tests. Reconcile them against the Paddle Sandbox dashboard and determine whether they are retained test subscriptions before any cleanup. The Live billing reconciliation is also still required before production entitlement cutover.
