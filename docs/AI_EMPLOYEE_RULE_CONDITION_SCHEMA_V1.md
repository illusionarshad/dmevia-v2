# DMEvia Universal Rules Engine — Condition Contract v1.0

**Status:** Proposed deterministic evaluation contract; design only.  
**Date:** 2 December 2026  
**Branch:** `backup/pre-ai-employee-2026-12-02`

## 1. Purpose

Define a constrained, versioned format for approved DMEvia rules. The evaluator must produce the same result for the same normalized input facts, rule version, reference-data versions and evaluator version.

An LLM may help extract and draft conditions, explain results, and propose changes. It must not generate or execute arbitrary code, SQL, scripts, expressions, or unvalidated operators during an assessment.

This contract defines the structure and evaluation semantics. It does **not** supply clinical coverage criteria. Clinical/policy conditions must be derived from authoritative sources and approved by a qualified reviewer before activation.

## 2. Evaluation envelope

Each rule version carries:
- `condition_schema_version`: exact contract version, initially `1.0`.
- `date_basis`: the event date controlling this rule (for example `DOS`, `ORDER_DATE`, `DELIVERY_DATE`, `AUTHORIZATION_DATE`, `CLAIM_SUBMISSION_DATE`).
- `effective_from` / `effective_to`: the interval during which this approved rule version is active. These are not substitutes for `date_basis`.
- `conditions_json`: expression using only the operators and fact keys permitted by this contract.
- `outcome_json`: explicit result mapping and explanation references.
- `dependencies_json`: exact supporting policy, reference-data and other rule-version dependencies.

An assessment envelope separately supplies:
- `assessment_id` and server-generated `assessed_at`.
- All known event dates, including DOS and any rule-specific trigger dates.
- Payer/program and plan context, service location, HCPCS/modifiers and normalized facts.
- Exact reference-data versions and jurisdiction resolution evidence.

The evaluator selects the event date named by `date_basis`. If it is absent, invalid, or ambiguous, the result is `NEEDS_VERIFICATION`; it must not fall back to `assessed_at`.

## 3. Expression grammar

The root expression is one of:

### 3.1 All conditions
```json
{
  "op": "all",
  "conditions": [
    { "fact_key": "claim.hcpcs_code", "operator": "in", "value": ["E1390"] },
    { "fact_key": "claim.place_of_service_state", "operator": "equals", "value": "CA" }
  ]
}
```

### 3.2 Any condition
```json
{
  "op": "any",
  "conditions": [
    { "fact_key": "claim.modifier", "operator": "in", "value": ["RR", "NU"] },
    { "fact_key": "claim.modifier", "operator": "is_missing" }
  ]
}
```

### 3.3 Single predicate
```json
{
  "fact_key": "claim.hcpcs_code",
  "operator": "equals",
  "value": "E1390"
}
```

### 3.4 Negation
```json
{
  "op": "not",
  "condition": {
    "fact_key": "claim.modifier",
    "operator": "equals",
    "value": "RR"
  }
}
```

Nested expressions are permitted only within the defined grammar. The initial runtime limit is a maximum nesting depth of 8 and a maximum of 100 child conditions per group. Empty `all` or `any` arrays are invalid. The runtime must enforce depth limits in addition to JSON Schema validation.

## 4. Allowed operators

The initial allowlist is deliberately small:
- `equals`, `not_equals`
- `in`, `not_in`
- `greater_than`, `greater_than_or_equal`
- `less_than`, `less_than_or_equal`
- `is_missing`, `exists`

Operator/type compatibility is validated before a rule version can enter review. Numeric comparisons require normalized numeric facts and explicit units where the fact catalog defines a unit. String comparisons use normalized values and documented case/whitespace rules. Date comparisons use ISO-8601 calendar dates and the declared date basis.

Do not support arbitrary SQL, JavaScript, Python, regular expressions, free-form JSONPath, external network lookups, or model-generated functions in the condition payload.

## 5. Fact catalogue

A rule may reference only a registered `fact_key` from a versioned fact catalogue. The catalogue defines:
- fact key and description;
- data type (string, boolean, integer, decimal, date, enum);
- allowed source and normalization rules;
- units and conversion rules where relevant;
- whether the fact may contain PHI;
- whether it is required, optional, or derived;
- validation constraints and provenance requirements.

Unknown fact keys are rejected during validation. The evaluator never interprets arbitrary fields supplied by a browser as trusted facts. Derived facts must record the deterministic derivation and input provenance.

Initial fact namespaces should separate `claim.*`, `service.*`, `payer.*`, `supplier.*`, `clinical.*`, `documentation.*`, and `reference.*`. The namespace alone does not grant authority; each key must be explicitly registered.

## 6. Missing and uncertain facts — three-valued logic

Each predicate evaluates to `TRUE`, `FALSE`, or `UNKNOWN`.

- Missing required fact: `UNKNOWN`, not `FALSE`.
- Invalid type, unrecognized value, conflicting sources or failed normalization: `UNKNOWN` plus a reason code.
- `all`: FALSE if any child is FALSE; TRUE only if all are TRUE; otherwise UNKNOWN.
- `any`: TRUE if any child is TRUE; FALSE only if all are FALSE; otherwise UNKNOWN.
- `not`: TRUE becomes FALSE; FALSE becomes TRUE; UNKNOWN remains UNKNOWN.

An UNKNOWN condition must not be silently treated as satisfied. The rule's outcome mapping must route UNKNOWN to `NEEDS_VERIFICATION` or a more specific missing-information state.

## 7. Outcome contract

Every rule must define explicit outcomes for:
- condition TRUE;
- condition FALSE;
- condition UNKNOWN.

Permitted result states for the first implementation:
- `CRITERIA_MET`
- `CRITERIA_NOT_MET`
- `NEEDS_VERIFICATION`
- `NOT_APPLICABLE`

Each outcome includes:
- stable reason code;
- plain-language explanation template;
- evidence IDs supporting the outcome;
- required missing facts, if any;
- severity (info, warning, blocker);
- product-specific display mapping (Coverage Radar or Biller Radar), without changing the underlying evaluation.

A rule result is not a guarantee of coverage, authorization or payment. Product workflows must add their own contextual disclaimers and verification steps.

## 8. Applicability and scope are evaluated before conditions

The engine must first resolve:
1. payer/program and plan applicability;
2. date basis and active rule version;
3. service geography and date-effective DME MAC assignment where relevant;
4. HCPCS code and applicable code-set version;
5. policy/source scope and dependencies.

If scope cannot be established, do not run a condition set as though the rule applies. Return `NOT_APPLICABLE` only when evidence establishes exclusion; return `NEEDS_VERIFICATION` when the scope is uncertain.

## 9. Evidence and provenance

Every material condition and outcome must be traceable to:
- one or more approved policy evidence records;
- the source document version and captured hash;
- the applicable rule version;
- reviewer and approval decision;
- evaluator and fact-catalogue versions.

A generated explanation may paraphrase evidence but must not create new criteria. Store the exact evidence references used in each assessment result.

## 10. Validation and activation gates

Before a proposed rule version can be approved:
1. Validate JSON against the exact schema version using the committed JSON Schema Draft 2020-12 document at `schemas/rule-condition-v1.0.schema.json`.
2. Validate fact keys and operator/type compatibility against the fact catalogue.
3. Validate date basis, effective interval and scope references.
4. Validate evidence links and source-version status.
5. Run unit, missing-data, negative, applicability and effective-date tests.
6. Run regression tests against the full affected test set.
7. Require human approval of the exact tested payload hash.
8. Activate only that exact approved payload; any edit creates a new proposal/version and invalidates prior test/approval state.

The evaluator must record the contract version, evaluator version, input hash, rule-version ID, reference-data versions and output hash for reproducibility.

## 11. Initial non-clinical contract test fixtures

These fixtures test the engine's mechanics only; they are not DME coverage rules.

**Fixture A — exact match**
- Fact: `claim.hcpcs_code = "E1390"`
- Condition: equals `"E1390"`
- Expected predicate: TRUE

**Fixture B — missing fact**
- Fact: `claim.hcpcs_code` absent
- Condition: equals `"E1390"`
- Expected predicate: UNKNOWN; outcome must not be criteria-met

**Fixture C — nested expression**
- Condition: all(`claim.hcpcs_code in ["E1390"]`, any(`claim.modifier equals "RR"`, `claim.modifier is_missing`))
- With E1390 and missing modifier: TRUE
- With E1390 and modifier NU: FALSE

**Fixture D — DOS versus assessment date**
- DOS: 2026-08-15
- Assessed at: 2027-02-10
- Rule date basis: DOS
- Rule effective interval includes 2026-08-15 but excludes 2027-02-10
- Expected: evaluate this rule version for the assessment because DOS is its trigger date.

**Fixture E — non-DOS trigger**
- DOS: 2026-08-15
- Claim submission date: 2027-02-10
- Rule date basis: CLAIM_SUBMISSION_DATE
- Expected: evaluate the rule against 2027-02-10; do not substitute DOS.

These are contract tests only. Clinical test outcomes require a qualified DME policy SME and source evidence.

## 12. Formal schema and validation status

The formal JSON Schema is committed at `schemas/rule-condition-v1.0.schema.json` (JSON Schema Draft 2020-12). It defines the recursive predicate, all/any group and not-expression grammar, rejects unknown properties, restricts operators, requires values except for `is_missing`/`exists`, and rejects empty groups.

Local validation completed with a standards-compliant Draft 2020-12 validator:
- Schema meta-validation: passed.
- Positive fixtures: 3 passed (simple predicate, nested all/any, negation).
- Negative fixtures: 4 rejected as expected (missing required value, forbidden value on `is_missing`, empty group, unsupported operator shape).
- SHA-256 of the committed schema file: `832be3d05b10b6876c7240da2ab803edab52ed7d64633e8d6e57ece5f05724c1`.

JSON Schema validates structure only. A separate runtime validator must enforce maximum nesting depth 8, fact-catalogue membership, operator/type compatibility, allowed enum values, unit rules, date-basis availability, evidence links, and payload size limits.

## 13. Remaining decisions before implementation

- Approve the initial fact catalogue and normalization/unit rules.
- Implement the separate assessment-run model and agree retention/access boundaries.
- Define evaluator implementation, deterministic test harness, version pinning and rollback procedure.
- Have a qualified policy SME review all pilot clinical rules and expected outcomes.

**Current state:** This document is a proposed contract. No SQL DDL, evaluator code, Edge Function, or production rule has been created or deployed.
