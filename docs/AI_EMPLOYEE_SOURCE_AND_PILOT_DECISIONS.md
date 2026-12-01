# AI Employee — Source and Pilot Decisions

**Status:** Architecture decision record  
**Date:** 2026-12-02  
**Branch:** `backup/pre-ai-employee-2026-12-02`  
**Scope:** Design decisions only. No production database, live website, or Edge Function changes.

## 1. DME MAC jurisdiction mapping

### Decision
Use the **CMS Medicare Coverage Database (MCD) contractor information attached to each policy record** as the primary, policy-specific jurisdiction applicability evidence. Use the current CMS “Who are the MACs” pages and current DME MAC jurisdiction map/list as the authoritative reference sources for the jurisdiction registry and contractor identity.

Do not make a static state-to-jurisdiction table the sole source of truth. A policy's displayed contractor/jurisdiction/state list must be captured with that policy version and its retrieval timestamp. Maintain dated, versioned jurisdiction reference records so historical dates of service can be resolved against the correct mapping.

### Resolution behaviour
1. Resolve the relevant DME MAC from the **place of service / beneficiary service location** and date of service, not supplier headquarters.
2. Confirm that the specific LCD or article is active for the date of service and that its MCD contractor scope includes the resolved jurisdiction/location.
3. Preserve the exact CMS contractor name, contract number, jurisdiction code, listed states/territories, source URL, retrieved timestamp, and content hash/snapshot.
4. If the location is ambiguous, the mapping sources conflict, or historical mapping cannot be established, return **Needs verification**. Never infer applicability from a generic map image alone.
5. Treat territories and outlying areas as first-class locations, not as US states or unsupported exceptions.

### Official starting sources
- CMS current MAC maps and lists: https://www.cms.gov/medicare/coding-billing/medicare-administrative-contractors-macs/who-are-macs
- CMS DME MAC Jurisdiction A page: https://www.cms.gov/medicare/medicare-contracting/medicare-administrative-contractors/who-are-the-macs-dme-mac-jurisdiction-a-ja
- CMS DME MAC Jurisdiction D page: https://www.cms.gov/medicare/medicare-contracting/medicare-administrative-contractors/who-are-the-macs-dme-mac-jurisdiction-d-jd
- Example policy-specific MCD contractor scope: Oxygen and Oxygen Equipment LCD L33797: https://www.cms.gov/medicare-coverage-database/view/lcd.aspx?LCDid=33797

**Important:** CMS contractor assignments and geographic coverage can change. Re-fetch and version the current official material; do not copy old maps or old state lists into permanent application logic.

## 2. HCPCS reference source and refresh

### Decision
Use the **CMS HCPCS Quarterly Update Alpha-Numeric public-use file** as the authoritative source for HCPCS Level II code reference data. Preserve each quarterly source file as an immutable source document/version, including its effective date and CMS page update/retrieval timestamps.

### Refresh cadence
- Check the CMS HCPCS Quarterly Update page weekly for a new or revised file.
- Import and validate a new quarterly file when CMS publishes it; do not assume a release exists merely because a calendar quarter has begun.
- Compare new files to the previous accepted version and produce a reviewable change set for additions, revisions, and discontinued codes.
- Keep historical code versions so a date-of-service query uses the code set applicable to that date.
- A code-set update is reference-data maintenance, not automatic approval of a coverage or billing rule. Rule changes remain separately reviewed and human-approved.

### Official starting sources
- CMS HCPCS Quarterly Update: https://www.cms.gov/medicare/coding-billing/healthcare-common-procedure-system/quarterly-update
- CMS HCPCS overview and coding decisions: https://www.cms.gov/medicare/coding-billing/healthcare-common-procedure-system

The CMS page states that the quarterly public-use file is the official update and that the effective date is identified in the file title.

## 3. First policy-family pilot

### Decision
Start with **Original Medicare Fee-for-Service home oxygen and oxygen equipment** as the first end-to-end pilot policy family.

This is a deliberately narrow pilot, not a claim that oxygen is the highest-volume or highest-value DME category. It is suitable for testing the architecture because the MCD record explicitly exposes all four DME MAC contractor scopes, links a national coverage determination, an LCD, and related policy/documentation articles, and includes date-effective versions.

### Initial source set
- NCD 240.2 — Home Use of Oxygen (national policy reference linked by the LCD).
- LCD L33797 — Oxygen and Oxygen Equipment.
- Policy Article A52514 — Oxygen and Oxygen Equipment.
- Standard Documentation Requirements Article A55426.
- CMS Medicare Learning Network oxygen compliance material may be used as explanatory secondary guidance, never as a replacement for the controlling policy documents.

### First test scenarios
Build a small, versioned scenario pack with qualified DME policy reviewers. At minimum:
1. Initial home oxygen assessment with a clearly documented qualifying Group I scenario.
2. Group II scenario requiring the additional clinical facts and documentation described by the active policy.
3. Group III scenario requiring review of the specific clinical condition and supporting evidence.
4. Portable oxygen request where qualifying testing occurred only during sleep — verify the policy's portable-system limitation.
5. A documented non-covered scenario from the active policy.
6. A claim/documentation readiness scenario that checks standard documentation and oxygen-specific article requirements separately from medical-necessity criteria.
7. A date-of-service boundary scenario spanning an LCD/article revision or effective-date change.
8. A location scenario in each DME MAC jurisdiction, including at least one territory, to test scope resolution.

These are test-design prompts, not pre-approved clinical determinations. Exact expected outcomes and evidence excerpts must be reviewed and signed off by a qualified DME Medicare policy subject-matter expert before they become regression tests.

### Safety boundary
- Pilot scope is Original Medicare FFS only.
- Do not silently apply this pilot to Medicare Advantage, Medicaid, commercial plans, or member-specific benefits.
- Do not return a payment guarantee or a probability-of-payment score.
- Separate national coverage criteria, local reasonable-and-necessary criteria, statutory/payment rules, documentation requirements, coding, and member eligibility/benefit verification.
- If any source is missing, outdated, conflicting, outside its effective period, or not applicable to the resolved jurisdiction, return **Needs verification**.

## 4. DOS-first assessment and historical versioning

Adopt **DOS-first, version-aware intelligence** as a mandatory product-wide design principle.

- Keep the Date of Service (DOS) separate from the date/time the biller enters or checks the claim (`assessed_at`).
- For coverage, medical-necessity, coding and documentation rules whose controlling source is effective on the DOS, evaluate the source/policy/rule and HCPCS code-set versions applicable to the DOS—even when the assessment occurs months later.
- Example: a service furnished in August 2026 and assessed in February 2027 must not automatically inherit a policy revision that only became effective in January 2027.
- Preserve the exact source, policy, rule and code-set versions evaluated in each assessment run. Reassessment creates a new run; it does not overwrite the earlier result.
- Do not assume every rule is triggered by DOS. A rule may instead depend on order date, delivery date, authorization date, claim submission date or another event. Each rule must declare its date basis; if that trigger date is missing or unclear, return **Needs verification**.
- Do not use the assessment timestamp as a substitute for a required policy trigger date.

## 5. Source storage and monitoring implementation notes

- Use a **private Supabase Storage bucket** for the initial implementation, not a public bucket. Keep the captured archive inaccessible to browser clients; access it through trusted server-side functions only.
- Use unique version-specific object paths and SHA-256 checksums. Treat the archive as create-only at application level; do not overwrite captured versions. Maintain backups and periodic checksum verification because a private bucket alone does not make objects immutable.
- Keep signed URLs short-lived and issue them only after server-side admin authorization.
- Retain original downloaded files and HTML/PDF snapshots with immutable version metadata, restricted server-side access, retention, and backup. Do not expose source files through public URLs.
- Store source URL, source publisher, document identifier, version/revision, publication/update date where available, effective start/end dates, retrieved timestamp, content hash, parser version, and extraction status.
- Monitoring should be source-specific: weekly discovery checks for MCD policy and CMS jurisdiction pages; weekly check for HCPCS page changes, with quarterly file ingestion when a new release appears. Do not interpret a page timestamp change alone as a substantive policy change.
- Keep raw source capture, extracted structured facts, AI interpretation, proposed rule, test results, and human decision as separate linked records.

## 6. Approval gates before implementation

Before any production-facing rule is activated:
1. A qualified DME Medicare policy reviewer validates the source relationships, applicability logic, test scenarios, and expected results.
2. The proposed rule passes deterministic regression tests against the approved scenario pack.
3. A human administrator explicitly approves the exact rule version and effective date.
4. The activation event is auditable and reversible.

**Current state:** These decisions establish the design direction only. No SQL DDL, schema, storage bucket, monitoring job, or production migration has been created or applied.
