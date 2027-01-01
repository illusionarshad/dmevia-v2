# DMEvia Compliance Suite — Feature Backlog

Status: Updated 2027-01-01 (CMS archive import verified).

## Active feature work

1. **Pre-Bill HCPCS Quick-Check + DME Billing Workflow Intelligence**

   **Completed and verified**
   - Private RLS-protected CMS source/release registry, deterministic evaluators and service-role-only import/evaluation RPCs.
   - CMS January 2027 HCPCS: 8,929 procedure rows; DMEPOS fee schedule: 3,538 combinations / 187,514 state rates; PEN: 50 combinations / 2,650 state rates. Exact source checksums and counts verified.
   - CMS PA list: 82 codes with normalized phase/state/date logic; F2F/WOPD: 105 codes with 106 effective periods; statutory PMD history safeguards.
   - CMS DME MAC state map: 56 state/territory rows. MCD LCD snapshot: 58 active DME MAC LCDs, 1,917 HCPCS associations, 135 related-article references, 85 related-NCD references and 57 revision-history dates.
   - Article staging: 1,972 metadata records. NCD staging: 357 metadata records and 594 linked benefit-category rows (zero orphan rows). Article/NCD releases remain `received` and are excluded from automated policy logic. Article effective dates are nullable per CMS dictionary; NCD coverage-level code 4 remains manual review. NCD narrative and coding crosswalks are not imported.
   - `evaluate-prebill-reference` Edge Function v5 is active with JWT verification, authenticated-user validation, live Basic/Professional/Enterprise subscription gating, strict non-PHI input allowlist and service-role-only orchestration.
   - Orchestrator uses DOS for purchase PA and initial delivery date for rental PA. It always returns overall `not_evaluated`; individual source checks are reference signals only.
   - Backend regression fixed: removed duplicate DOS-based PA evaluation from the HCPCS code evaluator so rental PA is evaluated once using initial delivery date.
   - Regression tests passed for HCPCS code status, PA state/phase boundaries, nationwide phase expansion, ST exception manual-review flags, non-FFS program exclusion, rental date-basis enforcement and F2F/WOPD effective-date boundaries.
   - Security audit: private reference tables have RLS enabled; anon/authenticated have no direct SELECT; service_role-only execution for evaluators and orchestrator.
   - Live Pre-Bill results renderer is deployed and verified with synthetic non-PHI data. It displays nested HCPCS checks, effective dates, source versions, LCD references/revisions, fee references and explicit not-evaluated states. Mobile layout and browser syntax checks passed.
   - Platform workflow guidance covers Brightree, NikoHealth, DMEWorks!, Bonafide/WellSky and generic systems. CPR+ is clearly marked legacy with a CareTend transition checklist and official WellSky link.
   - Admin UI copy now accurately states Article body/coding tables are excluded and NCD staging is metadata-only. Live public page verified.

   **Remaining work**
   - Obtain/import the official CMS Article type lookup table, then validate type semantics and determine whether safe Article metadata matching adds value. Do not infer numeric Article type IDs.
   - Keep NCD narrative/coding crosswalks outside automated coverage logic; if they are ever staged, validate CMS source fields, licensing and applicability first.
   - Review source freshness/update process for HCPCS, DMEPOS/PEN, PA/F2F, DME MAC mapping and weekly MCD snapshots; add stale-source warnings and repeatable refresh QA.
   - Complete full regression audit of existing Supabase authentication, Paddle live subscription entitlements, navigation and Compliance Suite workflows.
   - Verify all current platform guides against vendor documentation during scheduled maintenance; no third-party access or integrations are implied.
   - Paid-subscriber end-to-end browser test is deferred until the first real customer, as agreed.

   **Safety constraints**
   - No PHI or patient/claim identifiers in the initial release.
   - No coverage, medical-necessity, claim-acceptance, reimbursement or payment determination; no guarantees.
   - Fail closed when a source, version, date, payer context or jurisdiction is missing, stale or conflicting.
   - Keep CMS Article/NCD releases unapproved and out of automated logic.
   - Preserve Basic, Professional and Enterprise plans, Paddle checkout, Supabase authentication and the warm DMEvia theme.
   - No third-party affiliation, endorsement, certification, partnership, API integration or live account access claims. Any future API/import requires documented authorization, approved terms, security review and user consent.

## Deferred features

1. **Staff Training Log & Completion Certificates**
   - Record staff training completion against Learning Hub courses.
   - Generate dated completion certificates and an auditable training log.
   - Requires account-level persistence, user identity, permissions and certificate verification.

## Previously delivered features

- Effective-Date Calendar
- Printable Compliance Action Kits
- TPE & Denial-Prevention Readiness Tracker
- Claimed & Verified Directory Listing (completed for this phase)

Preserve existing supplier directory behavior, shared header/footer and all current authentication, billing and subscription workflows when implementing new features.

## Current verified status — 2027-01-01 (supersedes older pending notes above)

- CMS January 2027 HCPCS, main DMEPOS and PEN releases are imported and validated. Read-only database counts: 8,929 HCPCS rows; 3,538 DMEPOS fee combinations / 187,514 state-rate entries; 50 PEN combinations / 2,650 state-rate entries.
- CMS PA list (82), F2F/WOPD list (105), DME MAC state map (56 state/territory rows) and MCD LCD snapshot (58 LCD documents) are validated. Related LCD data: 1,917 HCPCS associations, 135 related-article links, 85 related-NCD links and 57 revision-history records.
- MCD Article and NCD snapshots are present in private staging (1,972 articles; 357 NCDs; 594 NCD benefit-category rows) but remain received / unapproved. Article narrative and NCD coverage text are not enabled for automated coverage logic.
- evaluate-prebill-reference Edge Function is active at version 5 with JWT verification. It verifies a valid user and active live Basic, Professional or Enterprise subscription before calling the service-role-only dmevia_prebill_reference_check orchestrator. Purchase PA uses date of service; rental PA uses initial delivery date. The orchestrator deliberately returns overall not_evaluated; individual checks are reference signals, not coverage adjudication or payment prediction.
- Live public smoke tests passed for page loading, form rendering, 390px mobile layout (no horizontal overflow), platform selector, rental PA date-basis behaviour and logged-out request blocking. Paid-subscriber E2E is intentionally deferred until the first real customer and is not a pre-launch blocker.
- Next engineering priorities: validate MCD Article/NCD ingestion and applicability semantics; improve the results UI with evidence links and clear per-check limitations; run a broad regression audit of authentication, Paddle, navigation and existing Compliance Suite workflows.

## Pre-Bill platform guide correction — 2027-01-01
- CPR+ is no longer listed as a current supported platform. WellSky's official transition notice states CPR+ end of service was scheduled for December 2024 and points customers toward CareTend. The Pre-Bill selector now labels CPR+ as legacy and provides a migration/records-reconciliation checklist.
- Live site verification: the public Pre-Bill page (HTTP 200) now displays the CPR+ legacy selector and WellSky transition link. The public Pre-Bill admin page (HTTP 200) now correctly says NCD import is metadata-only and does not import narrative text or coding crosswalks.
- Dynamic guide script syntax check passed. Paid-subscriber tests remain deferred until first real subscriber.
- Latest results UI expansion is now live and verified: PA phase/state/date-basis and exception-review flags, official PA guide link, fee amount/base-year/rural/category/jurisdiction/modifier context, and LCD source checksum/coverage disclaimer.

- Official vendor source links are being added to each platform workflow guide (Brightree, NikoHealth, DMEWorks!, Bonafide/WellSky and CPR+ legacy/CareTend); code syntax passes, live propagation pending.

- Vendor-source links are confirmed live and working across all five vendor/legacy selectors; platform-neutral mode correctly omits a vendor link.
- LCD lookup now selects the latest validated CMS snapshot and fails closed when the snapshot is more than 14 days old; synthetic freshness regression passed.

## CMS Article schema reconciliation — 2027-01-01
- Retrieved CMS Article Data Dictionary (last updated 2026-10-06). Confirmed `ARTICLE_TYPE_LOOKUP` is a separate lookup table keyed by `article_type_id` with `description` and `last_updated`; Article `article_type` must join to that lookup. Numeric IDs must not be interpreted without importing this table.
- Confirmed `ARTICLE_X_HCPC_CODE` and `ARTICLE_X_HCPC_CODE_GROUP` are separate association tables. The current metadata-only Article import does not contain these relationships; no HCPCS association can be inferred from Article title, CMS coverage-policy reference or LCD related-Article pointers.
- Current Article table is latest version only. Article `article_end_date` and revision end date are nullable; an approved status alone does not establish effective applicability. Article body/coding tables remain intentionally excluded from current staging.
- Next safe build step: add private Article type lookup staging and controlled association metadata ingestion, with exact archive checksum, keys and foreign-key reconciliation. Keep all Article-derived checks informational until effective-date, contractor/jurisdiction and applicability are verified.
- Added private CMS Article type lookup staging (`private.dme_mcd_article_type_lookup`) and service-role-only idempotent batch RPC. Migration applied to Supabase and committed (`1b9a09469a26bb473deaca564afe30682d3f2e00`). Import remains empty until the official `ARTICLE_TYPE_LOOKUP` rows are extracted from the pinned CMS Article ZIP; no type labels are guessed and Article release remains unapproved.

## CMS Article archive ingestion build — 2027-01-02
- Added and applied a production migration preserving the CMS Article HCPCS `range` marker exactly as `B`, `E`, `M` or `N`; the existing boolean `is_range` remains a derived compatibility field. The batch RPC now validates and stores the original marker.
- Added `supabase/functions/ingest-cms-mcd-article-archive/index.ts` and deployed `ingest-cms-mcd-article-archive` v1 with JWT verification and explicit administrator-role validation.
- The importer downloads the pinned official CMS current Article archive, verifies its SHA-256, extracts the nested CSV archive, imports Article metadata, the official type lookup, and the four supported Article association tables in idempotent batches of 100.
- Dry-run is the default. Commit requires explicit `commit: true`. It excludes drafts, validates the 1,972 expected Article base records, checks type-lookup coverage, checks association references for orphans, and validates the CMS HCPCS range markers.
- Article body text remains excluded. The release is not approved and no Article-derived compliance decisions are enabled.
- Production database currently remains unchanged by this importer: 1,972 Article metadata rows remain staged; type lookup and association tables remain empty. The authenticated end-to-end dry-run is pending a current admin user session token.
