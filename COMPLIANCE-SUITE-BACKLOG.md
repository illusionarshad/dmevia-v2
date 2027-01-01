# DMEvia Compliance Suite — Feature Backlog

Status: Updated 2027-01-02 (CMS Article archive imported and production-audited; Article release remains unapproved).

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
   - CMS Article archive ingestion and type lookup import are complete. Remaining Article work is applicability analysis only: resolve version differences in existing LCD-to-Article references, determine why effective dates are absent in the current snapshot, and assess type-specific semantics before any product integration. Do not enable Article-derived decisions.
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
- MCD Article and NCD snapshots are present in private staging. Article: 1,972 metadata rows, 6 type lookup rows, 17,392 HCPCS links, 1,701 HCPCS-group links, 26,763 contractor links and 258 primary-jurisdiction links. NCD: 357 metadata rows and 594 benefit-category links. Both releases remain received / unapproved; Article narrative and NCD coverage text are not enabled for automated coverage logic.
- evaluate-prebill-reference Edge Function is active at version 5 with JWT verification. It verifies a valid user and active live Basic, Professional or Enterprise subscription before calling the service-role-only dmevia_prebill_reference_check orchestrator. Purchase PA uses date of service; rental PA uses initial delivery date. The orchestrator deliberately returns overall not_evaluated; individual checks are reference signals, not coverage adjudication or payment prediction.
- Live public smoke tests passed for page loading, form rendering, 390px mobile layout (no horizontal overflow), platform selector, rental PA date-basis behaviour and logged-out request blocking. Paid-subscriber E2E is intentionally deferred until the first real customer and is not a pre-launch blocker.
- Next engineering priorities: complete Article applicability analysis (108 of 135 LCD related-Article references point to an older Article version than the current Article snapshot; all 135 Article IDs exist, 27 version pairs match exactly); investigate why the 1,972 imported Article rows have null effective_date; improve results evidence links and limitations; run a broad regression audit of authentication, Paddle, navigation and existing Compliance Suite workflows.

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


## CMS Article production import and integrity audit — 2027-01-02

- Deployed Article archive importer v5 with JWT verification, explicit administrator-role validation, pinned CMS archive SHA-256 verification, dry-run default, full preflight validation and idempotent 100-row batches.
- Corrected CMS HCPCS identifier validation: CMS HCPCS IDs are five-character alphanumeric values, not numeric-only. The production import RPC stores the CMS code in both the current `hcpc_code_id` and compatibility `hcpcs_code` fields, preserving the original B/E/M/N range marker.
- Imported and independently verified exact production counts: 1,972 Article documents; 6 Article type lookup rows; 17,392 Article-HCPCS associations; 1,701 Article-HCPCS-group associations; 26,763 Article-contractor associations; 258 primary-jurisdiction associations. Release checksum matches the pinned archive SHA-256 and release status remains `received`.
- Integrity audit: 1,972 unique Article ID/version pairs; zero invalid statuses; zero draft-marked rows; zero invalid HCPCS IDs; zero legacy/current HCPCS code mismatches; zero invalid range markers; zero orphan references across all four association tables; zero contractor/state identifier format errors; all checked association hashes match the pinned archive.
- Official Article type lookup values in use: ID 1 Article; ID 3 SAD Exclusion Article; ID 5 Response to Comments; ID 6 Billing and Coding. Lookup also includes IDs 2 FAQ and 4 Article. Numeric IDs are not interpreted without this lookup.
- Applicability caution: the first import exposed a field-mapping defect: the importer expected non-CMS aliases (`publication_date`, `effective_date`, `article_revision_end_date`, `icd10_document`, `cms_coverage_policy_reference`) instead of the CMS dictionary fields (`article_pub_date`, `article_eff_date`, `article_rev_end_date`, `icd10_doc`, `cms_cov_policy`). The resulting null date fields were not evidence that CMS supplied no dates. Importer v6 now maps the exact CMS field names and checks required CSV headers; a metadata-only production refresh is pending an authenticated administrator request. Status A alone must not be treated as proof of effective applicability.
- Cross-snapshot audit against the validated LCD snapshot: all 135 LCD related-Article references have a matching Article ID in the current Article snapshot, but only 27 match the exact Article version; 108 reference older versions. CMS documentation confirms this is expected to occur because Current Article downloads include only the latest version and older versions are available through the MCD Archive. Preserve exact version references; the current snapshot alone cannot resolve historical versions.
- Article body text, narrative, and CPT/ICD coding tables remain excluded. No Article-derived coverage, medical-necessity, payment or claim decisions are enabled. Keep Article release `received` until date/version/contractor applicability and licensing review are complete.
- Security and isolation recheck: all six Article tables have RLS enabled; anon and authenticated roles have no direct SELECT; Article import RPC execution is service_role-only. The production Pre-Bill orchestrator contains no Article-table references.
- Next safe phase: investigate CMS Article date-field semantics and the 108 historical-version LCD references; build an informational, version-aware cross-reference only after source semantics are confirmed. Preserve fail-closed prebill behaviour.


## CMS Article field mapping correction — 2027-01-02

- CMS Article Data Dictionary (updated 2026-10-06) confirms the exact base-table fields: `article_pub_date`, `article_eff_date`, `article_end_date`, `last_updated`, `article_rev_end_date`, `date_retired`, `icd10_doc`, `cms_cov_policy` and `display_id`. The current importer had used several non-CMS aliases, causing nullable metadata fields to be imported as null.
- Corrected `ingest-cms-mcd-article-archive` Edge Function to v7. It maps the official CMS column names, rejects missing expected CSV headers instead of silently importing blank values, supports an explicit metadata-only refresh that re-upserts Article metadata/type lookup without rewriting the already verified 48,092 association rows, and reports field-population counts during dry-run. JWT verification and administrator-role validation remain enabled.
- Source changes committed as `bd03128f0c1c77ffaf0beb04ed21569ca90646df` and `bd5b5f094c280cb3c2c8d35a27cc637f3c557cbe`; production Edge Function v7 is active (deployment SHA `c1456528c6b2b4e130d8f39dc802df65007f4f72badeb2320f5b7a35745640b1`). Do not mark the metadata correction complete until an authenticated administrator runs `{"commit":true,"metadata_only":true}` and the resulting date-field counts are verified.
- CMS confirms Current Article downloads contain only the latest version per Article; historical versions are available through the MCD Archive. The 108 older-version LCD cross-references are therefore a historical-version availability issue, not evidence of broken Article IDs or corrupt crosswalks.
- Official references: CMS Article Data Dictionary (last updated 2026-10-06) and CMS MCD Downloads page. Article release remains `received`; no Article-derived compliance decisions are enabled.

## CMS Article metadata refresh — 2027-01-02 (production verified)

- Authenticated administrator executed the importer v7 metadata-only production refresh successfully with `commit: true`. The response confirmed `imported: true`, 1,972 Article metadata records and 6 type lookup rows; `association_import_skipped: true`.
- Independently verified production database counts by joining all Article tables to release `CMS-MCD-ARTICLE-2026-12-27`: 1,972 Article documents; 6 Article type lookup rows; 17,392 HCPCS associations; 1,701 HCPCS-group associations; 26,763 contractor associations; 258 primary-jurisdiction associations. All four association tables retained their pre-refresh counts and were not rewritten.
- Independently verified corrected field populations against production: publication_date 1,972; effective_date 1,091; end_date 0; last_updated_date 1,972; article_revision_end_date 1; date_retired 0; cms_coverage_policy_reference 796. These exactly match the importer dry-run and commit response.
- The release checksum still matches the pinned CMS archive SHA-256 and release status remains `received`. The metadata refresh does not approve the release, import Article body text, or enable Article-derived compliance decisions.
- The prior backlog statement that metadata refresh was pending is superseded. Remaining work is semantic/applicability analysis only: effective-date interpretation, historical version resolution, contractor/jurisdiction applicability and licensing review. Preserve exact historical version references and fail-closed Pre-Bill behaviour.

## CMS Article applicability analysis — 2027-01-02

- Completed read-only production analysis; full findings and reproducible counts are in `docs/CMS-ARTICLE-APPLICABILITY-ANALYSIS.md`.
- CMS semantics confirmed: `article_eff_date` is the compliance/effectiveness date and is nullable; `last_updated` is version creation date; status `A` means approved, not necessarily effective. Publication, effective, last-updated, article-end, revision-end and retirement dates must remain distinct.
- Effective-date distribution: type 1 Article 116/119 populated; type 3 SAD Exclusion 8/8; type 5 Response to Comments 0/833; type 6 Billing and Coding 967/1,012. Missing effective date must remain unknown/manual review, never inferred from publication date. Six SAD exclusion records have future effective date 2027-01-16. Ten records have future publication date 2027-01-24 but no effective date.
- LCD cross-reference audit: 135 references; 27 exact Article ID/version matches and all 27 have exact contractor matches; 108 point to older versions; zero missing Article IDs. Preserve historical version pointers; never substitute the current version.
- No Pre-Bill or Article compliance logic changed. Release remains `received`, Article staging remains private, and Article-derived decisions remain disabled.
- Historical-version retrieval is technically supported by the CMS Coverage API's version-specific Article endpoint, but the endpoint requires a license-agreement token. **Licensing incident (2027-01-02):** the CMS license-agreement endpoint was accessed during the authorization workflow; its HTTP 200 response explicitly stated that visiting the endpoint constituted acceptance and returned a temporary token. The token was not used to retrieve Articles, was not stored in the repository, and no historical Article retrieval occurred. Do not state that no agreement was accepted. This repository note does not determine enforceability, contracting-party identity, or legal scope.
- **Hard stop:** do not request another token, call licensed Article endpoints, retrieve historical versions, redistribute potentially licensed content, or enable Article-derived customer-facing/AI features until qualified counsel has reviewed the complete terms and acceptance event, and CMS/the relevant rights holders have clarified the planned commercial use in writing or required licences are obtained. Preserve existing data and audit records pending review. Continue independent work outside restricted content.
- The 108 historical Article versions remain blocked; do not overwrite the Current Article snapshot.

- Post-analysis security recheck (2027-01-02): all six Article staging tables retain RLS; anon/authenticated have no direct SELECT; service_role retains SELECT. All six Article import batch RPCs remain service_role-only. The production `dmevia_prebill_reference_check` function definition has no Article or NCD staging references.
- Analysis report committed as `docs/CMS-ARTICLE-APPLICABILITY-ANALYSIS.md` (commit `4556845309eaf49d096645a0a514e5671458a201`). Backlog analysis update committed as `f846e141c128d9eef402deff89662180c580aaee`.

## Rule Radar automation security hardening — 2027-01-02

- Read-only audit found that the candidate monitor used prefix-only URL checks and followed redirects while fetching source pages. This could accept lookalike hostnames (for example, an official hostname followed by an attacker-controlled suffix) and allow source metadata to redirect the service-role monitor to an untrusted destination.
- Fixed in `scripts/rule_radar_monitor.py`: exact HTTPS hostname allowlist for Federal Register and FDA; reject URL credentials and non-standard ports; validate each candidate URL against its source-specific host; disable redirects during page verification and hold non-2xx/redirect responses.
- Added `tests/test_rule_radar_monitor.py` covering official host acceptance, lookalike/untrusted host rejection, redirect refusal and no network call for rejected hosts.
- Commit: `a30da1c4855f504c3a5686d574b4fa4e0498b2e6` (monitor hardening); regression tests commit: `e9b9a027502874687de50e373ad87fdf2dded918`.
- This change affects only the external candidate-monitor script. It does not change published Rule Radar content, Supabase data, subscriber entitlements, Pre-Bill logic or deployment state.

## Pre-Bill request-boundary hardening — 2027-01-02

- Read-only review found that the Pre-Bill Edge Function checked the request's declared Content-Length but then buffered the entire body with `req.text()` before enforcing the 4 KB limit. Requests without a reliable Content-Length could therefore allocate an oversized body before rejection.
- Replaced unbounded body buffering with a streaming reader capped at 4,096 bytes. The reader cancels as soon as the limit is exceeded; the existing field allowlist, non-PHI contract, authentication, subscription entitlement and SQL-level rate limit remain unchanged.
- Source commit: `1d959407b5ea717526375ef66e212db7030b5358`.
- Deployed `evaluate-prebill-reference` to production as version 6 with JWT verification enabled. Deployment SHA: `336370a639f347848da6a3dc8b4fba7d4d4d244efb54e61803d7819687791b54`.
- No customer-facing Pre-Bill decision logic or reference data was changed. Live end-to-end request testing remains pending an authenticated user session.

## Rule Radar source-freshness correction — 2027-01-02

- Rechecked all four published alerts against current official CMS/Federal Register pages. Two CMS pages had been updated after the corresponding Rule Radar summaries were approved:
  - Round 2028 licensure guide: CMS's December 22 update introduced a 60% bid-evaluation threshold and a 10-business-day response process for bidders below it; the prior alert reflected the superseded November 12 wording.
  - Brace OTS classification: CMS moved the specified PCL changes from December 1, 2026 to February 1, 2027; the prior alert displayed the superseded date.
- Corrected both records in place and moved them through the existing review workflow to `pending_review`, unpublished, so stale guidance is no longer shown to subscribers.
- Updated the existing Round 2028 registration draft using CMS's December 3 registration-is-open notice (node 813), including the current registration and bid-window dates. It is also `pending_review` and unpublished.
- Three updated Round 2028 alerts are now pending administrator review. The two unaffected published alerts remain published. No review gate was bypassed and no alert was auto-published.
## Rule Radar entitlement, source and presentation audit — 2027-01-02

- Audited the public Rule Radar page, subscriber feed, administrator console, monitor script, regression tests and live Supabase policies.
- Confirmed the member-feed SELECT policy enforces plan rank in the database (Basic < Professional < Enterprise), requires a live Paddle subscription, and restricts access to published content. This is not relying on client-side filtering. Admin insert/update/delete policies require the private administrator check; subscription SELECT is owner-scoped.
- Confirmed the scheduled monitor calls the service-role-only submit_verified_rule_radar_for_review RPC. It creates unpublished pending_review records and does not approve or publish them. The separate legacy publish_verified_rule_radar_alert function is not executable by service_role or client roles under its current ACL; it is not used by the monitor.
- Read-only live content inventory: 6 rows total; 2 approved/published alerts; 3 CMS alerts awaiting review; 1 internal test record awaiting review without source metadata. The test record remains unpublished and was not deleted, preserving the audit trail.
- Verified current primary sources for the two published alerts and current Round 2028 notices. The CMS PPA FAQ clarifies that the one-year probationary period starts on the supplier's first claim, and that the relevant enrollment approval must occur on or after October 15, 2026. The published PPA alert was corrected in place to include both clarifications and the official CMS FAQ link. The alert remains approved/published; no approval status was changed.
- Verified the Federal Register prior-authorization notice's October 28, 2026 implementation date and January 26 / April 26, 2027 phased dates for upper-limb orthoses. Verified CMS's December 22, 2026 Round 2028 licensure update (60% threshold and 10-business-day response) and February 1, 2027 brace PCL change. The three corresponding records remain pending review and unpublished.
- Added the shared warm DMEvia theme and shared footer assets to rule-radar-member.html and rule-radar-admin.html, preserving their existing account, billing and review actions. Landing page already references the shared theme/header/footer assets.
- No changes were made to subscription entitlements, Paddle events, Pre-Bill logic, CMS Article/NCD staging, or restricted content.
- Remaining Rule Radar work: browser-verify the new member/admin presentation at desktop and mobile widths; add an automated CI run for the monitor regression tests; inspect the full pricing/checkout configuration against the live Paddle plan mapping; review source freshness for every published item before expanding categories.
## Paddle webhook request-boundary hardening — 2027-01-02

- Read-only review of the live Paddle webhook found that the public endpoint read the entire unauthenticated request body with req.text() before signature verification, without a size bound.
- Added a streaming 1,000,000-byte cap that rejects oversized bodies with HTTP 413 and cancels the stream immediately; normal raw-body signature verification, 5-second timestamp tolerance, environment-specific secrets, idempotent event processing and subscription ownership checks remain unchanged.
- Added the deployed function source to supabase/functions/paddle-webhook/index.ts so the production implementation is version-controlled.
- Deployed paddle-webhook v26 with verify_jwt=false (Paddle signature verification remains the endpoint's authentication mechanism). Deployment SHA: 97af3cbe582014676acf0d63e2f08c0001ffa4e8975be09615d968bb6c249fcd. Repository commit: d71c1aefb2ecda7d641a460437cfa9e4a6c8bb82.
- Deployment was confirmed active and the deployed source contains the streaming limit and 413 response. A live signed Paddle delivery test was not run, to avoid creating or replaying a billing event.

## Rule Radar regression CI — 2027-01-02

- Added a GitHub Actions workflow to compile the Rule Radar monitor and run its URL-boundary regression tests on relevant pushes and pull requests.
- First run completed successfully: Python 3.12 setup, dependency install, monitor compilation and all regression tests passed.
- Workflow run: https://github.com/illusionarshad/dmevia-v2/actions/runs/53199973833.
## Learning Hub AI semantic validation and publication hardening — 2027-01-02

- Following explicit approval, C3 (Billing, Claims and Reimbursement) and C4 (Compliance, FWA and Equipment Operations) were moved from published to draft. Their lessons were also moved to draft; published_at history was retained. No customer enrollments existed; the recorded enrollments were admin test accounts.
- Added the authenticated `learning-semantic-qa` Edge Function (JWT required, admin-only). It retrieves registered official sources from an allowlist, supports HTML/text and PDF attachments, reviews lesson claims plus assessment questions/private answer keys with the configured OpenAI model, requires exact source quotations/page references, validates HTML quotations, and persists run/findings to the private semantic QA ledger.
- The review fails closed for unavailable/incomplete source coverage, stale sources, uncertain/unsupported/contradicted claims, assessment issues, ungrounded evidence, and CPT/CDT/UB-04 references. It is explicitly not a legal/regulatory certification.
- Added source retrieval timestamps and source/version snapshots to semantic runs. Added a service-role-only atomic publication gate that rechecks course and lesson versions, source snapshots, semantic run freshness, deterministic QA freshness, assessment questions and private answer keys before publishing questions, assessments, lessons and the course together.
- Updated the Learning Hub admin workflow to run deterministic QA first, then AI semantic QA automatically for draft courses. It skips a semantic run only when its prompt, lesson versions and source snapshot remain current. If a passing semantic review exists but publication was transiently blocked, the UI retries the database publication gate without rerunning the model.
- Updated admin preview to show regulatory-review status and source expiry. The workflow dashboard now exposes semantic findings and source snapshots.
- Removed the sole CPT reference found in C3-L02. The lesson now focuses on CMS-maintained HCPCS Level II and its DB content version was incremented.
- Corrected C3-L01's stale PMD LCD description: CMS LCD L33789 v49 became effective December 20, 2026 and is now in effect; v38 ended December 19, 2026. Updated the lesson and its source-register metadata. CMS primary source confirms the effective date and current status.
- Added GitHub Actions checks for Learning Hub inline JavaScript syntax and Deno type-checks of semantic QA/admin-preview functions. A prior run passed both checks and GitHub Pages build; the latest commit's checks are in progress.
- Remaining execution dependency: the semantic reviews themselves must be triggered with an authenticated DMEvia admin session from the Learning Hub admin panel. The current chat connection has no admin JWT, so no model run has been fabricated or recorded. C3/C4 remain safely unpublished until the full two-layer validation passes.
## Pre-Bill source-approval audit — 2027-01-02

- Found a release-state defect: several CMS releases had `validation_status='validated'` even though their own validation notes explicitly said they were staging-only, awaiting independent full validation, or not approved for automated evaluation. Pre-Bill helper functions were checking structural validation alone.
- Added `automation_approval_status` as a separate fail-closed gate (`blocked` by default) with scope, approver, timestamp and notes fields. Updated HCPCS, PA, F2F/WOPD, MCD LCD, DMEPOS fee and PEN fee lookups to require explicit automation approval as well as structural validation. All existing releases remain blocked; no release was approved.
- Updated import flows so a source re-import resets any prior automation approval. Verified the reset RPC in a rolled-back test transaction. A non-PHI SQL test of the Pre-Bill evaluator now returns `not_evaluated` with the explicit reason that source releases are not approved for automated evaluation.
- This preserves the existing Pre-Bill boundary: no CMS Article/NCD staging data is used by the evaluator; no coverage, medical-necessity or payment decision is made.

## CMS MCD Article/NCD legal-hold enforcement — 2027-01-02

- Paused the CMS MCD Article archive, Article/NCD metadata and mixed LCD/Article/NCD archive Edge Functions with HTTP 410 responses. Existing staged data was not deleted and remains private.
- Disabled the corresponding Pre-Bill admin UI upload/validation controls and removed direct Article/NCD ZIP download links. The page now states that imports are paused pending counsel and rights-holder review.
- Revoked `service_role` execute permission on all Article/NCD metadata import RPCs and LCD-related Article/NCD/revision-history import RPCs. Verified only the database owner retains execute permission. Current LCD document/HCPCS metadata ingestion remains separately staged and blocked from automated use.

## Learning Hub semantic QA execution blocker — 2027-01-02

- Deterministic QA now passes for both C3 and C4 after unpublishing their associated assessments and questions as well as the courses and lessons. All content remains draft.
- The new AI semantic QA function and scheduler executed successfully through authentication and persistence, but the OpenAI Responses API returned HTTP 429 `insufficient_quota` / `credit_balance_exhausted`. No lesson passed semantic review and neither course was republished.
- Paused the semantic QA cron schedule to prevent repeated failed calls. The admin UI also backs off after a recent quota failure. The request-sync job remains active. Once API credits are available, the semantic scheduler can be re-enabled and C3/C4 can be reviewed automatically.
- This is the only current execution dependency: add credits to the OpenAI API project used by DMEvia (or supply a funded API key). No key or token needs to be pasted into chat.
