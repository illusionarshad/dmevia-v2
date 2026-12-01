# DMEvia Assessment Run Data Model v1.0

**Status:** Design proposal; not deployed  
**Date:** 2 December 2026  
**Branch:** `backup/pre-ai-employee-2026-12-02`

## 1. Purpose and boundary

An assessment is an auditable, reproducible evaluation of a specific claim-readiness or published-policy question using the exact approved rule, policy, code-set and evaluator versions available for the relevant trigger dates.

Assessment history is separate from the immutable regulatory source and rule-authoring tables. It is also separate from product-specific workflow records. The shared assessment record captures the common evaluation envelope; Coverage Radar and Biller Radar retain their own product-specific input and workflow data.

No production assessment table, patient intake, PHI workflow or evaluator has been created by this document.

## 2. Core principles

1. **Append-only runs:** never edit an assessment result in place. A re-check creates a new run linked to the prior run.
2. **DOS-first, not DOS-only:** preserve DOS and every other relevant event date. Each rule declares its `date_basis`; the evaluator selects that event date. Never substitute `assessed_at` when a trigger date is missing.
3. **Exact reproducibility:** retain immutable IDs for each rule version, policy version, source document version, HCPCS code version, jurisdiction assignment, fact-catalogue version, condition-schema version and evaluator build used.
4. **Evidence at decision time:** preserve the exact evidence references and the applicability decision for each rule result.
5. **No silent assumptions:** unresolved payer, plan, location, code, date or missing required fact produces Needs Verification.
6. **Minimum necessary information:** shared assessment tables should not contain patient name, date of birth, member ID, address, claim documents or free-text clinical notes. If future product workflow requires PHI, it must be separately assessed and stored under a deliberately designed HIPAA/security boundary.
7. **Product separation:** a common assessment envelope is not permission to merge Coverage Radar and Biller Radar workflows, data collection or outputs.

## 3. Proposed private schema

Create a separate non-exposed schema, `dmevia_assess`, for common assessment records. Keep product-specific data in separately designed private product schemas/tables. Do not expose these tables through the Supabase Data API.

### 3.1 `dmevia_assess.assessment_runs`

One immutable row per assessment execution.

| Field | Type | Purpose |
|---|---|---|
| id | uuid PK | Unique run ID |
| product_key | text | `COVERAGE_RADAR` or `BILLER_RADAR` |
| workflow_reference | text nullable | Opaque product workflow/claim reference; no patient identifier |
| run_number | integer | Monotonically increasing run number within workflow |
| prior_run_id | uuid nullable FK self | Previous run when reassessed |
| status | text | `COMPLETED`, `NEEDS_VERIFICATION`, `FAILED`, `CANCELLED` |
| payer_program_id | uuid nullable | Canonical payer programme reference |
| payer_plan_reference | text nullable | Opaque plan key where plan-specific resolution is required |
| date_of_service | date nullable | DOS; nullable only for workflows/rules that genuinely do not require it |
| event_dates | jsonb | Typed, validated event-date map (order, delivery, authorization, submission etc.) |
| assessed_at | timestamptz | Server-generated assessment timestamp |
| service_location | jsonb | Normalized non-personal service geography (country, state/territory, ZIP prefix if justified) |
| hcpcs_inputs | jsonb | Normalized codes/modifiers supplied for the assessment |
| normalized_facts | jsonb | Only registered fact keys and values; no arbitrary client fields |
| fact_catalogue_version | text | Exact fact catalogue version |
| condition_schema_version | text | Exact rule-condition JSON Schema contract version |
| evaluator_version | text | Immutable evaluator build/version identifier |
| jurisdiction_resolution | jsonb | Resolved jurisdiction/assignment IDs, evidence and reason; explicit unresolved state allowed |
| input_sha256 | text | Hash of canonicalized assessment inputs and event dates |
| output_sha256 | text | Hash of canonicalized aggregate output |
| summary_result | text | Product-neutral aggregate state |
| summary | jsonb | Structured counts/reasons; no unbounded model-generated narrative |
| created_at | timestamptz | Insert timestamp |

Constraints and indexes:
- Unique `(product_key, workflow_reference, run_number)` where workflow_reference is present.
- `run_number > 0`; `assessed_at` server generated.
- `prior_run_id` cannot equal `id`; enforce same product/workflow lineage in service logic or a safe database constraint/trigger.
- `date_of_service` is a calendar date, not a timestamp.
- `event_dates` keys must be drawn from a versioned date-event catalogue and values must be ISO dates; no free-form date basis strings.
- Index `(product_key, workflow_reference, run_number desc)`, `(assessed_at desc)`, and `(summary_result, assessed_at desc)` only after query patterns are confirmed.
- Make the row append-only for application roles. Corrections are represented by a new run with a reason, never by rewriting old inputs/results.

### 3.2 `dmevia_assess.assessment_rule_results`

One row per evaluated rule version in a run.

| Field | Type | Purpose |
|---|---|---|
| id | uuid PK | Result row ID |
| assessment_run_id | uuid FK | Parent assessment run |
| rule_id | uuid | Stable rule identity |
| rule_version_id | uuid | Exact immutable version evaluated |
| applicable_trigger_date | date nullable | Actual date selected using this rule's date_basis |
| date_basis | text | Copied from evaluated rule version for audit |
| applicability_result | text | `APPLICABLE`, `NOT_APPLICABLE`, `NEEDS_VERIFICATION` |
| condition_result | text | `TRUE`, `FALSE`, `UNKNOWN`, or `NOT_EVALUATED` |
| outcome | text | Contract outcome: `CRITERIA_MET`, `CRITERIA_NOT_MET`, `NEEDS_VERIFICATION`, `NOT_APPLICABLE` |
| reason_codes | jsonb | Stable machine-readable reason codes |
| missing_fact_keys | jsonb | Registered facts required but unavailable |
| evaluated_facts | jsonb | Minimal fact subset actually used by this rule |
| policy_version_ids | jsonb | Exact applicable policy versions considered |
| hcpcs_code_version_ids | jsonb | Exact code-set versions considered |
| jurisdiction_assignment_ids | jsonb | Exact dated geographic/contractor assignments considered |
| dependency_versions | jsonb | Other immutable dependency IDs and versions |
| result_sha256 | text | Hash of canonical result payload |
| evaluated_at | timestamptz | Evaluation timestamp |

Constraints:
- Unique `(assessment_run_id, rule_version_id)` unless a documented multi-instance rule design is adopted.
- `applicable_trigger_date` must equal the date selected from the run's event_dates for that rule's date_basis; validate in evaluator/service logic and regression tests.
- If applicability is unresolved, `condition_result` must be `NOT_EVALUATED`; do not evaluate conditions for a rule whose scope is not established.
- `UNKNOWN` cannot map to `CRITERIA_MET`.
- Result rows are append-only.

### 3.3 `dmevia_assess.assessment_evidence_refs`

Links the assessment result to exact evidence used at evaluation time.

| Field | Type | Purpose |
|---|---|---|
| id | uuid PK | Link ID |
| assessment_run_id | uuid FK | Parent run |
| assessment_rule_result_id | uuid FK | Rule result |
| policy_evidence_id | uuid nullable | Exact evidence passage |
| source_document_version_id | uuid nullable | Exact captured source version |
| rule_version_id | uuid | Rule version supported/limited |
| evidence_role | text | `SUPPORTS`, `LIMITS`, `EXCEPTION`, `SCOPE`, `CONTEXT` |
| locator_snapshot | jsonb | Page/section/paragraph locator as used |
| passage_sha256 | text nullable | Hash of exact evidence passage |
| captured_at | timestamptz | Time the evidence was attached to this result |

Require at least one stable evidence reference for every material policy-derived result. Evidence references are append-only. Avoid duplicating large source passages; point to immutable captured evidence and retain a locator/hash snapshot.

## 4. Date resolution contract

For each rule:
1. Read the immutable rule version's `date_basis`.
2. Resolve that basis to one named event date from the assessment's validated event-date map.
3. If absent, invalid, conflicting or ambiguous, record `NEEDS_VERIFICATION` and `NOT_EVALUATED`.
4. Select rule, policy, code-set and jurisdiction versions using the date basis where those sources are date-effective.
5. Keep `assessed_at` only as the execution timestamp; it is never an implicit policy trigger date.
6. Persist the selected `applicable_trigger_date` and all selected version IDs on the result row.

Example: DOS 2026-08-15, assessed_at 2027-02-10. A rule with date_basis DOS is evaluated using the policy/rule/code versions applicable on 2026-08-15. A separate rule with date_basis CLAIM_SUBMISSION_DATE uses the submission date if supplied and valid. Neither rule silently borrows the other date.

## 5. Deterministic serialization and hashing

To make hashes meaningful:
- Define one canonical JSON serialization contract (UTF-8, stable key ordering, normalized dates, explicit decimal representation, no NaN/Infinity).
- Hash the canonical input envelope, each rule result and aggregate output with SHA-256.
- Include schema version, fact-catalogue version, evaluator build, rule version IDs and reference-data version IDs in the hashed envelope.
- Do not include volatile display text, request IDs or timestamps in the input hash unless they affect evaluation.
- Keep the original normalized input snapshot required for reproducibility, subject to the minimum-data/PHI boundary.

A hash alone does not make an assessment reproducible; the referenced immutable rule and reference-data versions must remain retained and retrievable.

## 6. Access, retention and privacy

- Schema is private and excluded from exposed Data API schemas.
- No direct `anon` or ordinary `authenticated` table access.
- Trusted backend functions only; human administrative reads require verified JWT plus caller-scoped admin-row check against `public.dmevia_admins`.
- Enable RLS as defence in depth and explicitly define grants.
- Product users see only product-appropriate result projections through authorized server endpoints.
- Establish retention, deletion, legal-hold, backup and audit policies before storing real assessment data.
- Do not store patient identifiers or claim attachments in the shared assessment tables. If the workflow later needs PHI, stop and complete privacy, HIPAA role, BAA, encryption, access, retention and incident-response design first.

## 7. Failure and rerun behaviour

- Invalid condition JSON, unknown fact key, unsupported operator/type, missing trigger date, stale/uncertain policy version or unresolved jurisdiction must prevent a criteria-met result.
- Infrastructure failure is `FAILED`, not `NEEDS_VERIFICATION`; these are different operational conditions.
- Re-running creates a new `assessment_runs` row and new result/evidence rows. Link it with `prior_run_id`; never update the earlier result.
- If a rule is corrected after a previous assessment, preserve the prior result and explain the difference in the new run (for example, corrected input, newly captured source version or newly approved rule version).

## 8. Decisions still required before SQL

1. Confirm whether `workflow_reference` can be a random opaque ID generated by each product, with no external claim/member identifier.
2. Set product-specific retention periods and define deletion/legal-hold behaviour.
3. Approve the exact fact catalogue and date-event catalogue.
4. Define canonical JSON serialization and hash test vectors.
5. Have a qualified DME policy SME sign off the oxygen pilot rules and expected clinical outcomes.
6. Complete schema constraints, indexes, migration order and rollback plan.

**Current state:** Design only. No SQL DDL, tables, RLS policies, Storage bucket, Edge Function, evaluator code or production migration has been created or applied.
