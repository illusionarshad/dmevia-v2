# DMEvia AI Employee + Nationwide Rules Platform
**Architecture blueprint — draft v1.0**  
**Date:** 2 December 2026  
**Status:** Design only. No production database or live website changes authorised.

## 1. Product direction

DMEvia is a nationwide US DME intelligence platform. The architecture must support all 50 states and applicable US territories from the beginning. We must not design a Texas-only product and retrofit it later.

The rollout of verified policy content can be staged, but the data model, policy applicability logic, and product interfaces must be nationwide-capable.

## 2. The AI Employee is a core product capability

**Role:** DMEvia Regulatory Intelligence Officer.

It is not merely a chatbot or a scheduled scraper. It is a controlled, multi-step intelligence system that:

1. Monitors authoritative federal and payer/contractor sources.
2. Detects new, revised, withdrawn, and future-effective policy material.
3. Retrieves and preserves source evidence.
4. Extracts policy scope, codes, jurisdictions, effective dates, criteria, documentation, and exceptions.
5. Resolves which policies may apply to a given payer, product/HCPCS, place of service, jurisdiction, and date of service.
6. Drafts human-readable explanations and machine-readable rule proposals.
7. Runs validation and regression tests against existing rules.
8. Routes proposals for human review and approval.
9. Publishes approved versions to the shared rules knowledge base and prepares corresponding Rule Radar intelligence.
10. Tracks source freshness, rule versions, decisions, and audit history.

The AI may research, compare, explain, propose, and test. It must not independently activate a material coverage-rule change or publish regulatory advice without authorised human approval.

## 3. Nationwide Medicare policy applicability

The system must distinguish and evaluate, rather than conflate:

- **NCD — National Coverage Determination:** national Medicare coverage policy.
- **LCD — Local Coverage Determination:** coverage policy issued by a Medicare Administrative Contractor (MAC) within its jurisdiction.
- **LCD-related Policy Article:** associated coding, billing, and documentation guidance; it must be linked to the relevant LCD and version where applicable.
- **Other authoritative material:** statutes, regulations, CMS manuals, transmittals, fee schedules, competitive bidding rules, and applicable program instructions.
- **Medicare Advantage policy:** plan-specific coverage and authorization rules; do not assume Original Medicare rules alone settle a Medicare Advantage inquiry.

### Applicability resolver inputs

At minimum:
- Payer/program and plan type (Original Medicare, Medicare Advantage, Medicaid, commercial, etc.).
- HCPCS code and relevant modifiers.
- State/territory and service location/ZIP where needed.
- Date of service.
- Supplier/provider context where relevant.
- Diagnosis and clinical/documentation facts only to the extent needed for the specific policy test.

### Resolver behaviour

1. Identify the payer/program first. Do not apply Original Medicare policy automatically to another payer.
2. For Original Medicare DMEPOS, determine the correct DME MAC jurisdiction using the applicable service-location rules and authoritative jurisdiction mapping. Do not infer jurisdiction from a Texas pilot or from the supplier's headquarters.
3. Retrieve national policy candidates (including NCDs) and applicable local policy candidates (LCDs and related Policy Articles).
4. Verify exact HCPCS/code-group scope, jurisdiction, effective/termination dates, revision history, and any stated exclusions or exceptions.
5. Evaluate the relevant national and local requirements together. Do not assume every NCD automatically makes an LCD irrelevant, or that every LCD found in search results applies. Record the policy relationship and the reason each source is included or excluded.
6. If no applicable LCD exists, say so; do not invent a local requirement.
7. If jurisdiction, code, date, payer, or policy relationship cannot be established confidently, return **Needs verification** rather than guessing.
8. Preserve the source citations and evidence supporting every applicability decision.

The exact precedence and interaction rules must be validated against CMS authority and qualified Medicare policy expertise before production use. The engine should preserve source hierarchy and policy relationships explicitly rather than relying on a simplistic universal precedence rule.

## 3.1 DOS-first, version-aware assessment

Every assessment must keep the Date of Service (DOS) separate from the date/time the biller enters or checks the claim. For rules whose controlling policy is keyed to DOS, the engine must retrieve and evaluate the policy, related LCD/Policy Article, HCPCS and approved rule versions effective for the DOS—not the later assessment date. Preserve the exact versions evaluated and the assessment timestamp as separate facts.

Do not assume every requirement is DOS-triggered. Some rules may depend on order, delivery, authorization, claim submission or another event date. Each rule must identify its triggering date basis; missing or ambiguous trigger dates result in **Needs verification**, not substitution of the assessment date. A later reassessment creates a new immutable result and does not overwrite the earlier assessment.

## 4. Shared Universal Rules Engine

Coverage Radar and Biller Radar use the same canonical policy/rules layer, but have separate workflows and outputs.

### Canonical policy record

Each policy/rule should carry:
- Stable rule ID and version.
- Payer/program, plan, jurisdiction, state/territory and applicable geography.
- HCPCS codes/code groups, modifiers, diagnosis criteria and relevant conditions.
- Rule type: coverage, medical necessity, documentation, coding, prior authorization, supplier/provider, or billing.
- Effective-from, effective-to, publication and revision dates.
- Structured conditions, outcomes, exceptions and dependencies.
- Official source URL, source title, section/page/paragraph, captured evidence and source snapshot/hash.
- Source authority/type, confidence, verification state and last-checked timestamp.
- AI proposal, reviewer, approval decision, approval timestamp and change rationale.
- Regression tests and links to superseded/superseding versions.

Rules must be machine-readable and separate from user-interface code. The engine should be deterministic for the same inputs and rule version; an LLM may assist research and explanation but must not silently invent or alter executable conditions at assessment time.

## 5. Product responsibilities

### Coverage Radar — front-desk coverage assessment
Purpose: help supplier staff understand published coverage criteria and identify what must be verified before promising a patient anything.

Separate these result layers:
1. **Published policy assessment:** whether public coverage criteria appear to support the item based on entered facts.
2. **Member benefit verification:** active eligibility, plan benefits, network, deductible/coinsurance, and authorization status. This requires an authorised live payer/clearinghouse/portal integration; public policy research cannot confirm it.
3. **Claim/payment outcome:** final payment is determined by claim adjudication and cannot be guaranteed by Coverage Radar.

Traffic-light meanings:
- Green: reviewed criteria appear satisfied based on available information; not a payment guarantee.
- Yellow: missing facts, documentation, benefit verification, conflicting sources, or uncertainty.
- Red: a verified exclusion or unmet requirement is identified; show the exact reason and source.

### Biller Radar — pre-bill claim readiness
Purpose: check claim coding and supporting documentation before submission. Start with one claim at a time; design the same engine to support batch CSV/Excel processing later. Return explicit blockers, warnings, missing evidence, suggested corrections, and official citations—not a fabricated probability of payment.

### Rule Radar
Continue as the regulatory intelligence/news and alert product. Approved AI Employee findings can generate Rule Radar drafts, but publishing remains subject to the existing human review workflow.

## 6. AI Employee workflow and guardrails

**Source registry → monitor/ingest → preserve evidence → extract → classify → resolve applicability → propose structured rule → test → human approval → publish/version → monitor again.**

Required safeguards:
- Official/authoritative source allowlist and source-quality classification.
- Preserve source text/snapshot and exact evidence location.
- Distinguish source fact from AI interpretation.
- Detect conflicts, duplicates, amendments, withdrawals, and future-effective changes.
- Never silently overwrite a prior rule; create a new version and retain history.
- Regression tests for affected HCPCS codes, jurisdictions, dates, and representative scenarios.
- Human approval for all rule activation and public-facing material.
- Full audit log of source, model output, rule diff, tests, reviewer, decision, and publication.
- If evidence is incomplete or contradictory, stop and mark the proposal for review.

## 7. Privacy and compliance boundary

The first design should minimise patient information. Do not collect patient name, date of birth, member ID, address, or other direct identifiers unless a later verified workflow genuinely requires them.

Published-policy assessment can often be performed using non-identifying plan, geography, HCPCS, date, and relevant clinical facts. However, clinical facts may still be protected health information when linked to an identifiable person. If DMEvia later handles PHI or performs member-specific eligibility transactions, assess HIPAA roles, Business Associate Agreements, access controls, encryption, retention, logging, incident response, and vendor configuration before launch. Do not claim that a system is HIPAA-compliant merely because it avoids names.

## 8. Nationwide rollout strategy

**Architecture:** nationwide from day one.

**Content onboarding:** staged, measured by policy family and payer readiness—not restricted to one state.

Suggested order:
1. Federal Original Medicare foundations and national policies.
2. All DME MAC jurisdictions, including their LCDs and related Policy Articles, with code/jurisdiction/date validation.
3. Medicare Advantage plans and plan-specific requirements.
4. State Medicaid programs, with each state's rules maintained independently.
5. Commercial payers and plan variants.
6. Other relevant payer programs.

A staged release is acceptable only if the interface clearly identifies which payer/jurisdiction content is verified and which is not yet supported. Never imply nationwide coverage for a policy set that is only partially onboarded.

## 9. Implementation sequence

1. Approve this architecture and product boundaries.
2. Define the canonical data model and policy/rule schema.
3. Build a source registry and evidence/versioning layer.
4. Build NCD/LCD/Policy Article ingestion and the nationwide applicability resolver.
5. Create an internal review console for AI-proposed rules.
6. Build deterministic rules evaluation and regression tests.
7. Connect Coverage Radar and Biller Radar to the shared engine.
8. Add broader payer integrations and member-specific benefit verification only after privacy, contractual, and technical readiness.

## 10. Current implementation status

- Existing Rule Radar content and human review workflow: present in production.
- Existing rule-radar automation endpoint: can submit verified-source material into review; it is not yet the complete autonomous AI Employee described here.
- Dedicated canonical payer-policy database and executable coverage rules engine: not yet present.
- Coverage Radar and Biller Radar workflows: design only.
- This document is a blueprint on a backup development branch. No production schema, live website, or customer-facing workflow has been changed.

## 11. Definition of done for the first technical milestone

The first milestone is not a chatbot demo. It is a testable policy applicability prototype that can, for a selected Original Medicare DMEPOS scenario:
- identify the payer/program and relevant geography/date;
- resolve the correct DME MAC jurisdiction;
- find and cite applicable NCD, LCD and related Policy Article material;
- explain why each source applies or does not apply;
- return uncertainty rather than guess;
- produce a versioned, structured rule proposal;
- pass regression tests; and
- require human approval before activation.
