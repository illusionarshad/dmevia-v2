# DMEvia Initial Fact Catalogue & Runtime Semantic Validation Contract v1.0

**Status:** Proposed design; not a deployed evaluator.  
**Date:** 2 December 2026  
**Branch:** `backup/pre-ai-employee-2026-12-02`  
**Catalogue file:** `schemas/fact-catalogue-v1.0.json`

## 1. Purpose and boundary

This document defines the initial typed input vocabulary and semantic validation rules for the Universal Rules Engine. It complements `AI_EMPLOYEE_RULE_CONDITION_SCHEMA_V1.md` and the Draft 2020-12 structural JSON Schema.

The catalogue contains fact definitions, not clinical criteria. It does not state when an item is covered, payable, medically necessary, or compliant. No executable clinical DME coverage rule is included. Clinical pilot rules require authoritative policy evidence and qualified DME policy SME approval.

## 2. Catalogue contents

The versioned JSON catalogue registers the initial keys across these namespaces:

- `claim.*` — claim-line/header values and submission events.
- `service.*` — service geography and order/delivery/DOS events.
- `payer.*` — payer programme, plan, network, authorization and benefit-check context.
- `supplier.*` — supplier identity token, enrollment and accreditation status.
- `clinical.*` — diagnosis and clinical test facts; explicitly classified as sensitive health data.
- `documentation.*` — coded presence/review facts, not raw document text.
- `reference.*` — derived, version-pinned reference and registry identifiers.

Each fact declares its type, meaning, expected source, requiredness, PHI classification, workflow suitability, authority boundary and unit where relevant. Fact values and source trust are separate: a syntactically valid value is not automatically authoritative.

Direct identifiers are prohibited from this shared fact layer. Examples include patient/member names, dates of birth, member identifiers, Medicare/Medicaid identifiers, street address, phone, email, medical record number and claim number. Clinical facts remain sensitive even when direct identifiers are absent; they require an authorized workflow and appropriate privacy/security controls. Do not send PHI to an LLM or place it in shared logs.

## 3. Provenance and conflict policy

Every normalized fact must carry provenance metadata: source type, source-record reference, observed timestamp, normalization version and trust status. Trust statuses are controlled values: verified authoritative, verified supplier, user attested, derived or unverified.

The authority allowed for each fact is constrained by the catalogue. For example:
- CMS code validity and jurisdiction reference facts must be resolved from pinned official reference data.
- Member-specific benefit status must come from a live payer benefit response, not a public policy page.
- Network status must come from current plan-specific verification or a current executed contract, not payer-brand inference.
- Supplier-submitted information must remain labelled as supplier-submitted until independently verified.
- Derived facts must retain the deterministic derivation, input fact references and reference-data version.

If two material sources conflict, do not pick the newest or most convenient value automatically. Mark the fact UNKNOWN with a conflict reason and request verification. Source precedence may be applied only where a separately approved source policy defines it for that fact and context.

## 4. Type and normalization rules

| Type | Normalization and validation |
|---|---|
| string | Unicode NFC; trim outer whitespace; preserve case unless the key explicitly defines case-insensitive comparison. |
| enum | Accept only a value in the pinned allowlist/code map. Unknown values are invalid. |
| boolean | Native true/false only; do not coerce arbitrary strings such as “yes”. |
| integer | Base-10 integer; reject fractions and non-finite values. |
| decimal | Exact decimal arithmetic; reject NaN/infinity; no binary floating-point threshold rounding. |
| date | Valid ISO calendar date YYYY-MM-DD; reject ambiguous locale formats and impossible dates. |

Units are part of the fact contract. A numeric value with an absent, unsupported or incompatible unit is UNKNOWN. No implicit unit conversion is permitted. If conversion is approved, it must use a versioned deterministic conversion table and record original value, original unit, normalized value, normalized unit and conversion version.

## 5. Operator/type compatibility

| Operator | Allowed fact types | Value shape |
|---|---|---|
| equals / not_equals | string, enum, boolean, integer, decimal, date | One scalar of the exact compatible type |
| in / not_in | string, enum, boolean, integer, decimal, date | Non-empty array of compatible scalar candidates; fact itself is scalar |
| greater_than / greater_than_or_equal | integer, decimal, date | One compatible scalar |
| less_than / less_than_or_equal | integer, decimal, date | One compatible scalar |
| is_missing / exists | Any registered type | No value property |

String comparisons use the key's declared normalization. Enum comparisons use canonical codes, not display labels. Numeric comparisons require compatible units and exact decimal semantics. Date comparisons use calendar dates only. The evaluator must reject operator/type mismatches before execution; it must not coerce a string into a number or date.

### Precise presence semantics

- `is_missing` is TRUE only if the key is absent or explicitly null after normalization. It is FALSE if a valid value exists. If a value was supplied but is invalid, conflicting or untrusted, it is UNKNOWN — not missing.
- `exists` is TRUE only if a valid normalized value with acceptable provenance exists. It is FALSE if absent/null. It is UNKNOWN if supplied data is invalid, conflicting or its provenance cannot be established.
- For `in` and `not_in`, the candidate list must be non-empty, scalar and type-compatible. The fact value itself must not be an array.

## 6. Three-valued logic

Every predicate returns TRUE, FALSE or UNKNOWN:
- absent required value: UNKNOWN for ordinary comparisons;
- malformed type, invalid enum, invalid date, missing/incompatible unit, failed normalization, untrusted provenance or conflicting sources: UNKNOWN with a stable reason code;
- `all`: FALSE if any child is FALSE; TRUE only if all children are TRUE; otherwise UNKNOWN;
- `any`: TRUE if any child is TRUE; FALSE only if all children are FALSE; otherwise UNKNOWN;
- `not`: invert TRUE/FALSE; preserve UNKNOWN.

UNKNOWN must never be interpreted as criteria met. It routes to NEEDS_VERIFICATION or an explicit missing-information state. A verified exclusion may produce NOT_APPLICABLE; uncertainty may not.

## 7. Date-event catalogue and trigger resolution

The catalogue lists DOS, order date, delivery date, authorization date, claim submission date and assessment date. Each rule version declares exactly one `date_basis` when date-triggered. The resolver:
1. reads the rule's declared date basis;
2. maps it to the corresponding event fact;
3. validates the date and its provenance;
4. selects the policy/rule/reference versions effective on that event date;
5. returns NEEDS_VERIFICATION if the event date is absent, invalid, ambiguous or unsupported.

Never substitute `assessed_at` for a missing trigger date. Assessment date is audit metadata only. Some rules are triggered by a different event than DOS; the rule must name it explicitly. The initial catalogue records AUTHORIZATION_DATE as a reserved event mapping, but its fact key must be registered before a rule can use it.

A retrospective reassessment creates a new immutable run and does not overwrite the original result.

## 8. Runtime semantic validation pipeline

Run these gates in order. A failure must prevent execution and produce a stable reason code.

1. **Structural schema:** validate against the exact committed condition JSON Schema version.
2. **Resource guards:** enforce maximum nesting depth 8, maximum 100 children per group and 65,536-byte payload cap; reject cycles if the runtime representation permits them.
3. **Catalogue pinning:** load the exact fact-catalogue version pinned by the rule version; reject unknown or retired fact keys.
4. **Fact authorization:** check product/workflow allowlist and sensitive-data policy; reject direct identifiers and prohibited clinical facts for a workflow.
5. **Provenance:** validate required provenance fields, allowed source type and trust status; detect unresolved conflicting sources.
6. **Normalization:** apply the registered deterministic normalizer; validate type, enum membership, date validity, numeric range and unit.
7. **Operator compatibility:** enforce the matrix above and validate the predicate's value shape and type.
8. **Date basis:** resolve the declared trigger event; no implicit fallback.
9. **Applicability and scope:** verify payer/program/plan, service geography, jurisdiction, HCPCS/code-set version, policy scope and effective dates.
10. **Evidence/dependencies:** verify every evidence and dependency reference points to an approved, immutable version that is valid for the selected context.
11. **Deterministic evaluation:** evaluate using three-valued logic and exact pinned versions; record evaluator, schema and catalogue versions plus input/output hashes.
12. **Tests and governance:** run unit, negative, missing-data, conflict, effective-date and regression tests. Human approval is required for the exact tested payload hash before activation.

## 9. Required negative and boundary tests

The first semantic validator test suite must include at least:

| Test | Expected result |
|---|---|
| Unknown fact key | Reject before evaluation |
| String fact with numeric comparison | Reject operator/type mismatch |
| Missing value on equals | Reject structurally |
| Enum value outside pinned allowlist | UNKNOWN at fact ingestion / reject invalid rule literal |
| Numeric fact with missing or incompatible unit | UNKNOWN; no implicit conversion |
| Impossible date (e.g. 2026-02-30) | UNKNOWN |
| Direct identifier or prohibited PHI fact key | Reject workflow payload |
| Conflicting material sources | UNKNOWN with conflict reason |
| No declared/available trigger date | NEEDS_VERIFICATION; never use assessed_at |
| Non-DOS basis such as CLAIM_SUBMISSION_DATE | Resolve that event date, not DOS |
| `is_missing` with a supplied but invalid value | UNKNOWN, not TRUE |
| `exists` with untrusted provenance | UNKNOWN, not TRUE |
| `in` with scalar value or empty array | Structural/semantic rejection |
| Decimal threshold near boundary | Exact decimal comparison; no float drift |

Use synthetic, non-clinical fixtures only. Do not create a coverage threshold or policy outcome as a test fixture.

## 10. Initial implementation boundary

This is a design and catalogue deliverable only. The JSON file is a versioned registry proposal; it is not yet loaded into a database or runtime. No evaluator code, SQL DDL, Edge Function, clinical coverage rule or production change is included. Implementation should follow only after catalogue review, semantic-validator test design, privacy/security review and approval of the isolated development environment.

## 11. Open items before runtime implementation

- Review fact keys and authority mappings with DME operations and policy SMEs.
- Decide whether additional payer/plan identifiers are needed without introducing member identifiers.
- Add the missing authorization-date fact only with an agreed source/provenance model.
- Define the versioned unit-conversion registry and numeric ranges per fact.
- Define approved source precedence per fact/context; do not use a universal precedence assumption.
- Implement the validator and tests in an isolated branch/environment, then obtain review before any production migration.
