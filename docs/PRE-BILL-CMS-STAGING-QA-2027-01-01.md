# Pre-Bill CMS Staging QA — 2027-01-01

## Scope
Private CMS reference staging only. No release was approved and no public coverage evaluator was activated.

## Verified staging counts
- HCPCS Level II: 8,929 procedure codes.
- DMEPOS fee schedule: 3,538 combinations; 187,514 state records in source validation.
- PEN fee schedule: 50 combinations; 2,650 state records in source validation.
- LCD: 58 documents; 1,917 HCPCS associations; 135 related-article references; 85 related-NCD references; 57 revision-history dates.
- Article: 1,972 documents.
- NCD: 357 documents; 594 benefit-category relationships; zero unmatched and zero orphan relationships. Two NCD rows (73/v3 and 368/v1) carry coverage_level_code 4 and are tagged unrecognized_code_manual_review.
- PA: 82 requirements, each with normalized phase metadata.
- F2F/WOPD: 105 current list rows; 106 effective periods, preserving L1833 history.
- DME MAC state/territory map: 56 unique rows after adding AS, GU and MP to Jurisdiction D / Noridian.

## Source evidence
- HCPCS ZIP SHA-256: 3431c598c98c8a0821c15e1eb558f4db5dc6adbb9a4382e7a5d1e389bf2106dd
- DMEPOS/PEN archive SHA-256: 8ee53451f4021fa131df09c504d71b97a5b3eff8b95735779adad8e5dd1a0a5c
- LCD ZIP SHA-256: cbfd3be4479d30ebe92eccc1d0405ff5449e02e231a151e2599222aa05638587
- Article ZIP SHA-256: 5a920f20f372c3b0e4836109bd5fa08a53da003fd810be11e5d1624b7f8cbdd7
- NCD ZIP SHA-256: ada634dbfde6ca5df094491613473e2f52f6e61bc57dede1b5b320f8ec31e6da
- DME MAC assignment source is CMS live HTML (no archive checksum asserted): https://www.cms.gov/medicare/coverage/determination-process/local
- CMS Jurisdiction D source confirms Alaska, American Samoa, Arizona, California, Guam, Hawaii, Idaho, Iowa, Kansas, Missouri, Montana, Nebraska, Nevada, North Dakota, Northern Mariana Islands, Oregon, South Dakota, Utah, Washington and Wyoming: https://www.cms.gov/medicare/medicare-contracting/medicare-administrative-contractors/who-are-the-macs-dme-mac-jurisdiction-d-jd

## Security QA
- All private schema tables checked: RLS enabled.
- No anon/authenticated table grants found in private schema.
- PA, F2F/WOPD, DMEPOS fee and PEN fee evaluator/lookup functions: execute denied to anon/authenticated; service_role permitted.
- Private evaluators are fail-closed while release status is received and/or requirement status is unknown.

## Transactional evaluator tests
Temporarily changed selected release statuses to validated inside a transaction, invoked evaluators, then rolled back. No production release state was changed.
- Medicare Advantage PA query -> not_evaluated.
- Rental PA with date_of_service basis -> not_evaluated.
- PA requirement with row status unknown -> not_evaluated.
- F2F/WOPD requirement with row status unknown -> not_evaluated.
- DMEPOS lookup missing jurisdiction -> not_evaluated; no inference.
- PEN lookup with nonmatching exact modifier -> not_evaluated; no fallback.

## Known QA limitation / next steps
- All nine registered CMS releases remain `received`. Do not promote them yet.
- Need independent source reconciliation for all 56 jurisdiction rows against the current CMS table, especially all state rows (territories AS/GU/MP confirmed by CMS Jurisdiction D source).
- Need a full transactional positive-path evaluator suite using synthetic fixtures, including PA phase/state transitions, ST exception candidate, F2F historical intervals, exact DMEPOS/PEN matches, and fee date boundaries. Roll back every temporary release/status/fixture change.
- Need confirm current CMS article/NCD export eligibility semantics, including code 4 treatment. Code 4 is preserved but not interpreted.
- Need validate that the top-level pre-bill orchestration never converts missing/unapproved PA/F2F/coverage evidence into a pass. Current HCPCS-only function is intentionally limited and is not a complete adjudication engine.
- Need final source-to-database count/unique-key/checksum reconciliation and release-specific QA sign-off before any approval.
- No PHI in initial release; no platform integration claims; pricing references are not coverage/payment determinations.

## Operational note
The CMS jurisdiction map correction migration was committed in GitHub:
`supabase/migrations/20270101012000_complete_cms_dme_mac_territory_map.sql`
Commit: `2e97da4bc31168a47459268e22db0c2e7e314f20`
The same correction was applied to Supabase and verified at 56 unique entries.

## Additional evaluator QA and hardening
- Transactional positive-path tests (all temporary release/requirement status changes rolled back):
  - PA phased L0648 purchase in Texas: `prior_authorization_required`.
  - PA L0648 rental with `initial_delivery_date`: `prior_authorization_required`.
  - PA ST modifier candidate for L0648: `exception_candidate_review`, manual review and 50% prepayment review required.
  - F2F/WOPD L1833 on 2025-01-01: `not_listed_as_of_date`, with next period 2026-10-28.
  - F2F/WOPD L1833 on 2026-10-28: `f2f_wopd_listed`.
  - DMEPOS A4216 / TX / Jurisdiction J / OS: exact fee reference found; no coverage implication.
  - PEN B4034 / TX / no modifiers: exact PEN fee reference found; no coverage implication.
- Negative-path tests:
  - Medicare Advantage PA -> `not_evaluated`.
  - Rental with date-of-service basis -> `not_evaluated`.
  - PA requirement status `unknown` -> `not_evaluated`.
  - F2F requirement status `unknown` -> `not_evaluated`.
  - Missing DMEPOS jurisdiction -> `not_evaluated`.
  - Wrong PEN modifier -> `not_evaluated`; no fallback.
- Additional hardening applied to `private.evaluate_dme_prebill_code`: a PA row with `requirement_status <> 'active'` is now explicitly emitted as `not_evaluated`, rather than a generic warning. A transaction test confirmed the unknown row produces `not_evaluated`; an active row remains a warning pending full claim context.
- Migration: `supabase/migrations/20270101130000_fail_closed_top_level_prebill_unknown_pa_status.sql`
- Commit: `7c89243a475f6e9c1b36b5eee1f98011b75e46af`
- Positive-path tests temporarily changed statuses inside transactions and rolled back. All nine release statuses remain `received` in production.

## PA phase precedence correction
- Positive-path tests exposed a phase-reporting defect: the evaluator returned the first matching historical phase even when a later nationwide phase had already taken effect.
- Corrected evaluator to retain the latest effective phase that applies to the state.
- Transactional regression tests passed:
  - L0648 / CA / 2022-04-13 -> P1.
  - L0648 / TX / 2022-07-12 -> P2.
  - L0648 / TX / 2022-10-10 -> P3.
  - L0648 / WY / 2022-10-10 -> P3 nationwide.
- All test release/requirement status changes were rolled back.
- Migration: `supabase/migrations/20270101131500_select_latest_applicable_cms_pa_phase.sql`
- Commit: `c652fc6b9df8cc86517b190af8e958771cc526a7`

## MCD relationship and date integrity review
- LCD: 58 documents; all source status values are CMS `A` (active). The earlier QA count of zero used the incorrect predicate `status ILIKE 'active%'`; the correct active code is `A`.
- LCD HCPCS associations: 1,917; 1,917 unique source keys; zero orphan LCD documents; zero HCPCS codes missing from the staged January 2027 HCPCS set.
- LCD related-article references: 135; zero orphan LCD parents. 108 referenced article ID/version pairs do not match the current-latest Article export. These are historical version references, not automatically corrupt; preserve and resolve by article ID to current version only when an explicit current-document link is needed. Do not silently rewrite source version references.
- LCD related-NCD references: 85; zero orphan LCD parents. 59 referenced NCD ID/version pairs do not match the current-latest NCD export. Preserve as unresolved historical references; do not infer a replacement version.
- NCD benefit relationships: 594; zero orphan benefit rows. 357 NCD documents loaded. Coverage-level codes 1/2/3 are documented; two code-4 records remain `unrecognized_code_manual_review`.
- NCD date review: 12 records have termination dates earlier than the exported effective date; 139 lack implementation dates. Several appear to be CMS version/revision-history semantics (e.g. later version effective date with earlier termination field), so do not "fix" or normalize dates without confirming the official NCD version semantics. They remain staged metadata only and are not used for automated coverage conclusions.
- Article metadata: 1,972 rows, all status `A`; 881 have no effective date. These rows must not be treated as date-applicable without a supported date rule.
- No MCD coverage evaluator is enabled. LCD/article/NCD metadata and narrative are not a validated claim-coverage decision engine.

## Migration ledger alignment
- Compared `supabase_migrations.schema_migrations` against the repository after direct Supabase migration application.
- Found three migration filenames in GitHub whose timestamp prefixes did not match the versions recorded in Supabase. This would cause Supabase CLI to see them as unapplied and attempt duplicate execution.
- Corrected by renaming the three repository files to the exact applied versions:
  - `20270101110947_complete_cms_dme_mac_territory_map.sql`
  - `20270101111448_fail_closed_top_level_prebill_unknown_pa_status.sql`
  - `20270101111626_select_latest_applicable_cms_pa_phase.sql`
- Removed the three future-dated duplicate filenames. Re-fetched all corrected files from GitHub and verified the version/name entries in Supabase migration history match exactly.
- No new database migration was run as part of this filename alignment.

## CMS NCD coverage-level code dictionary check
- CMS MCD downloads page confirms each export ZIP includes its official data dictionary; current snapshot includes latest NCD document versions only. See https://www.cms.gov/medicare-coverage-database/downloads/downloads.aspx and https://www.cms.gov/outreach-and-education/mln/educational-tools/mln901347-how-to-mcd/mcd/mcd/chapter_6_downloads/.
- The available NCD data dictionary describes coverage-level values 1 = full coverage, 2 = restricted coverage, and 3 = no coverage. Code 4 is not defined in the published dictionary. Therefore the two code-4 records correctly remain `unrecognized_code_manual_review`; do not infer a meaning.
- CMS states NCDs do not contain claims-processing instructions or procedure/diagnosis code lists; they must not be treated as a standalone pre-bill adjudication source.

## Additional pre-bill logic and ingestion security review
- PA phase evaluator was transaction-tested against the staged L3761 phase record with the PA release/row temporarily marked approved inside a transaction, then rolled back. Results:
  - Texas on 2027-01-25: `not_required_as_of_date`, with P2 shown as the next phase.
  - Texas on 2027-01-26: P2 selected.
  - Florida on 2027-01-26: P2 selected (latest applicable phase, not stale P1).
  - Oregon on 2027-04-26: P3 nationwide selected.
  - Rental claim with DOS instead of initial delivery date: `not_evaluated`.
  - Medicare Advantage: `not_evaluated`, CMS FFS PA logic not applied.
- All temporary status changes were rolled back. The 82 PA rows remain `unknown`; the PA release remains `received`.
- Confirmed DME MAC residence map contains 56 state/territory rows, all with contractor assignment; release remains `received`.
- Found an ingestion-integrity weakness in the deployed Article/NCD metadata Edge Function: it checked only SHA-256 format, not the pinned CMS archive digest. Fixed and deployed version 7. It now rejects any Article or NCD upload unless the archive checksum exactly matches the registered official snapshot:
  - Article: `5a920f20f372c3b0e4836109bd5fa08a53da003fd810be11e5d1624b7f8cbdd7`
  - NCD: `ada634dbfde6ca5df094491613473e2f52f6e61bc57dede1b5b320f8ec31e6da`
- The checksum guard runs before any database RPC or import. Admin JWT and `dmevia_admins.role='admin'` checks remain in place; `verify_jwt=true`. Edge Function v7 is active.
- Committed the deployed v7 source to `supabase/functions/ingest-cms-mcd-policy-metadata/index.ts` so repository source matches the deployed implementation.
- All CMS releases remain unapproved. No MCD content has been promoted to coverage logic.

## Database advisor follow-up
- Added indexes for `dme_hcpcs_requirements.release_id` and `dme_rule_releases.supersedes_release_id` after Supabase performance advisor identified those foreign keys as unindexed.
- Applied migration `20270101112626_index_prebill_release_foreign_keys`; committed the matching migration file to GitHub. Re-ran the performance advisor: both pre-bill foreign-key findings cleared. The two new indexes currently show as unused because these staging relationships have low/no production query traffic; this is expected at this stage.
- Security advisor reports RLS-enabled tables in the private schema with no policies. This is intentional for the pre-bill source tables: no client role receives table access; service-role-only RPCs are the controlled ingestion/evaluation path.
- The remaining public SECURITY DEFINER warning is `public.learning_verify_certificate(uuid)`, which is the existing token-based public certificate verification endpoint. It returns only certificate verification fields for a supplied UUID token and is outside this pre-bill change. No privilege changes were made to avoid breaking certificate verification.
- Leaked-password protection remains disabled in project Auth settings; this is a project-level setting and was not changed during this pre-bill task.

## NCD metadata batch accounting correction
- Review of `prebill-admin.html` found that each NCD benefit-category batch resent the first NCD document as a placeholder because the Edge Function required a non-empty document array. That caused unnecessary duplicate upserts and could inflate the reported document-write count.
- Corrected the flow: NCD requests may now contain zero document rows when they contain benefit-category rows; the Edge Function skips the document RPC for an empty document batch. The admin page now sends `documents: []` for benefit-only batches.
- Article requests still require 1-100 document rows. NCD requests require at least one document or benefit row. The exact pinned archive checksum and administrator checks remain enforced.
- Deployed `ingest-cms-mcd-policy-metadata` version 8 (ACTIVE, JWT verification enabled) and committed matching source and admin-page changes to GitHub.
- No CMS data was re-imported as part of this code correction; existing staging row counts are unchanged.

## Refinement of historical MCD cross-reference counts
- The 108 LCD→Article references with missing exact versions all have a matching Article ID in the current-latest Article snapshot (0 missing Article IDs). This is a version mismatch, not a missing article identity. Example: Article 55426 is referenced at multiple historic versions while the current export contains version 132. Preserve the original version reference and expose any current-version link as a separate, explicitly labelled relationship.
- The 59 LCD→NCD references with missing exact versions split into 33 references whose NCD ID exists at a different current version and 26 references to NCD ID 0, which is absent from the NCD export. Preserve all source keys; do not substitute a different version or silently drop NCD ID 0.
- NCD benefit-category relationships have zero duplicate (NCD document, benefit-category) keys and zero orphan parent rows.

## Post-deployment verification for metadata ingestion v8
- Retrieved deployed Edge Function after deployment: version 8, status ACTIVE, `verify_jwt=true`.
- Compared deployed `index.ts` byte-for-byte with the GitHub `main` source; contents are identical.
- Retrieved `prebill-admin.html` from GitHub and confirmed the benefit-only NCD payload uses `documents: []`; the former duplicate-document placeholder is absent.
- Rechecked evaluator permissions: all five private pre-bill evaluators/lookups are executable by `service_role` only; `anon` and `authenticated` cannot execute them.
- No data import, release approval or production rule activation occurred during this verification.

## Database content reconciliation — 2027-01-01 follow-up
- HCPCS: 8,929/8,929 rows have non-empty short and long descriptions, activation dates, valid date ranges and recognized action codes. No missing status values or unknown action codes.
- DMEPOS main schedule: 3,538/3,538 combinations have exactly 53 state/territory entries each.
- PEN schedule: 50/50 combinations have exactly 53 state/territory entries each.
- MCD Article metadata: 1,972 unique Article IDs; all statuses are A/R; no draft/display IDs; all rows have source URLs. 881 rows have no effective date in the CMS export. Do not infer or manufacture an effective date; historical Article applicability requires source-document-level review.
- MCD LCD metadata: 58 unique active LCD IDs, all have original effective dates. One record has no revision effective date; this is not a missing original effective date.
- MCD NCD metadata: 357 unique NCD IDs, all have source URLs and source-file checksums. All 357 have coverage-level interpretation status not yet validated and have no indications/limitations or item/service description text in the metadata table. This is intentionally not treated as coverage-ready data.
- Twelve retired NCD records have termination dates earlier than the current metadata snapshot's effective/implementation dates. These appear to represent historic retirement dates carried in current records, not malformed dates; preserve source values and do not reject or rewrite them based solely on date ordering.
- MCD NCD benefits: 594 category rows, zero orphan parents and zero duplicate NCD/category keys.
- Current MCD imports are metadata snapshots only. No NCD coverage text or LCD/Article policy text has been promoted into executable rules. Coverage logic remains blocked until full document text, applicable effective/revision history, source-specific parsing and expert-reviewed interpretation are separately reconciled.

## Extended numeric and provenance QA
- HCPCS date/code check: 8,929/8,929 rows have valid Level II code shape, activation date and non-inverted effective range.
- Main DMEPOS: 3,538/3,538 combinations have 53 state objects each; all 187,514 state objects contain numeric original-base-year and updated-fee fields, a rural-indicator field, and no negative fee values. All top-level rows have valid jurisdiction and category values; no floor exceeds ceiling.
- PEN: 50/50 combinations have 53 state objects each; all 2,650 state objects contain numeric original-base-year and updated-fee fields, a rural-indicator field, and no negative fee values.
- PA list: all 82 rows have phase metadata; all remain requirement_status=`unknown`.
- F2F/WOPD list: all 105 rows have phase/effective-period metadata; all remain requirement_status=`unknown`.
- MCD source provenance: all 58 LCD, 1,972 Article and 357 NCD rows carry the exact archive checksum recorded in their release metadata; zero per-row checksum mismatches.
- These checks establish structural integrity and provenance only. They do not establish policy interpretation or justify changing release status from `received`.

## Authenticated Pre-Bill reference orchestration
- Added `public.dmevia_prebill_reference_check` as a service-role-only orchestrator for the existing HCPCS, PA phase, F2F/WOPD membership and LCD reference evaluators.
- Added private `dme_prebill_request_log` with RLS enabled and no client policies. The orchestrator enforces a per-user limit of 30 checks/minute and removes request-log rows older than two days.
- Database function rejects non-service-role execution; explicit grants verified: anon=false, authenticated=false, service_role=true.
- Required context is validated at both the Edge Function and database boundary. Purchase PA applicability must use DOS; rental PA applicability must use initial delivery date. Missing/null payer, claim, date or basis fields fail closed. Modifier input is capped at eight two-character alphanumeric values.
- Deployed `evaluate-prebill-reference` Edge Function v2 (ACTIVE, `verify_jwt=true`). It validates the Supabase user token, verifies an active live Basic/Professional/Enterprise subscription, accepts only an allowlist of non-PHI fields, rejects unknown fields, and invokes the service-role-only database orchestrator.
- Added a limited-beta form to `pre-bill-intelligence.html`. It collects HCPCS, DOS, beneficiary state, payer program, claim type, PA applicability date/basis, F2F/WOPD applicability date and optional modifiers. It does not accept patient names, DOB, MBI, claim number, address or clinical notes.
- Transaction test against the orchestrator returned `not_evaluated` for HCPCS, PA, F2F/WOPD and LCD, as expected because every relevant release remains `received`. Request log was rolled back and remained empty. Invalid rental PA date-basis was rejected.
- Verified deployed Edge Function v2 source matches the GitHub repository byte-for-byte.
- No release was approved and no coverage or payment conclusion was activated.

## Follow-up database integrity spot-check (2027-01-01)
- HCPCS table: 8,929 rows, 8,929 distinct codes; no missing activation dates, code statuses or short/long descriptions. Status distribution: 7,570 active and 1,359 terminated as represented by the imported date/status logic.
- Main DMEPOS fee schedule: 3,538 rows; every state_rates object has exactly 53 keys; no malformed/null state-rate JSON.
- PEN fee schedule: 50 rows / 36 distinct HCPCS codes; every state_rates object has exactly 53 keys; no malformed/null state-rate JSON.
- Requirement table: 187 rows; zero malformed HCPCS code values, missing effective-from dates or missing requirement types. PA subset: 82 unique codes, zero malformed phase arrays.
- MCD LCD data: 58 active LCD documents, 1,917 HCPCS associations, zero invalid code shapes, missing source URLs, missing source hashes or missing DME MAC jurisdiction arrays. One active LCD (39591 v11) has no revision-effective date but has an original effective date of 2024-04-07; this is not automatically treated as an error.
- MCD Article and NCD tables: 1,972 and 357 rows respectively; no missing source URLs or source-file hashes.
- All nine releases remain received. The checks above are structural spot-checks, not approval evidence. Do not promote any release until independent semantic/source reconciliation and evaluator test suites are complete.

## Partial HCPCS check status hardening
- Code review found that `private.evaluate_dme_prebill_code` changed its overall status to `warning` whenever a validated HCPCS row existed, even when the separate PA check remained `not_evaluated`. That could make a partial code-set check look more complete than it was.
- Updated the function so an HCPCS-only result keeps `overall_status='not_evaluated'`; the individual HCPCS check may still report `pass_limited` or `action_required`. PA sub-check remains explicitly `not_evaluated` unless separately validated.
- Transactional regression test temporarily marked only the HCPCS release validated, verified E0601 returned `overall_status=not_evaluated`, `hcpcs_validity=pass_limited`, and `prior_authorization=not_evaluated`, then rolled back. Production release status remains `received`.
- Migration: `supabase/migrations/20270101120403_prevent_partial_hcpcs_check_from_reporting_warning.sql`.

## Endpoint hardening follow-up
- Edge Function `evaluate-prebill-reference` is now v4 ACTIVE with `verify_jwt=true`.
- Entitlement accepts only live Basic/Professional/Enterprise subscriptions with `active` or `trialing` status and a future current-period end. `past_due` was removed to match the dashboard's active/trialing entitlement convention.
- Added a 4 KB request-body limit and strict calendar-date validation (round-trip ISO date check) before calling the database.
- Added a per-user PostgreSQL transaction advisory lock around the rate-limit count/insert so simultaneous requests cannot race through the 30/minute limit.
- The v4 Edge Function source is committed in `supabase/functions/evaluate-prebill-reference/index.ts`. The matching database migration is `20270101120429_serialize_prebill_rate_limit_per_user.sql`.
- Live paid-account end-to-end verification remains pending because the current subscription table contains only sandbox Basic records; no live paid subscription was available for a genuine entitlement test.

## Post-hardening security and orchestration review
- Rechecked all 17 private DME tables: RLS enabled; anon/authenticated have no SELECT grants; service_role has controlled SELECT access.
- Rechecked private pre-bill evaluators/lookups: anon/authenticated EXECUTE denied; service_role EXECUTE allowed. Public orchestration RPC is also service_role-only.
- Confirmed the CMS DME MAC state/territory map contains 56 unique entries and only valid DME MAC jurisdiction values A-D. (These are DME MAC policy jurisdictions, distinct from DMEPOS fee schedule jurisdiction codes D/J/L.)
- Confirmed DMEPOS fee table has 3,538 unique combinations, all with exactly 53 state/territory rates.
- Reviewed deployed pre-bill Edge Function source: JWT user validation, live Paddle subscription check for Basic/Professional/Enterprise, active/trialing status, current-period expiry, strict non-PHI input allowlist, request-size cap, date and modifier validation, server-side rate limit, and service-role-only RPC invocation.
- Confirmed Edge Function v4 is ACTIVE with JWT verification enabled and deployed source byte-for-byte matches GitHub main.
- Live authenticated paid-account request/response testing is not possible without an account session supplied by the project owner. No test claim or PHI should be used.
- Live static-page propagation remains unverified; GitHub push workflow runs were not returned for the recent documentation/migration commits.

## CMS HCPCS / DMEPOS / PEN import verified — 2027-01-01
- Owner ran the current CMS dry validation and then committed import. Import response reported exact archive checksums and expected parsed totals.
- Database independently rechecked after import:
  - HCPCS: 8,929 rows / 8,929 distinct codes; 0 invalid code shapes, 0 empty short descriptions, 0 empty long descriptions, 0 missing activation dates, 0 inverted effective ranges, 0 duplicate codes.
  - Main DMEPOS: 3,538 distinct fee combinations, 2,127 distinct codes, 187,514 state/territory entries; all 3,538 combinations have exactly 53 state keys; no malformed or negative fee objects; no duplicate composite keys.
  - PEN: 50 distinct combinations, 36 distinct codes, 2,650 state/territory entries; all 50 combinations have exactly 53 state keys; no malformed or negative fee objects; no duplicate composite keys.
- HCPCS checksum: `3431c598c98c8a0821c15e1eb558f4db5dc6adbb9a4382e7a5d1e389bf2106dd`.
- DMEPOS/PEN archive checksum: `8ee53451f4021fa131df09c504d71b97a5b3eff8b95735779adad8e5dd1a0a5c`.
- Release metadata reports `row_data_loaded=true` for all three. All three remain `validation_status='received'`; this is a staging import, not production approval.
- No automatic code coverage, fee entitlement, reimbursement or payment determination is enabled by this import.

## DMEPOS and PEN fee lookup integration
- Added exact CMS DMEPOS and PEN fee-reference calls to the service-role-only pre-bill orchestrator.
- DMEPOS lookup requires explicit CMS fee jurisdiction D/J/L and category; the system does not infer these from state or from the separate DME MAC A-D policy jurisdiction.
- PEN lookup uses exact HCPCS + modifier 1 + modifier 2 + state match. Up to two submitted modifiers are used in their entered order; no substitute/fallback modifier combination is selected.
- UI now exposes optional explicit DMEPOS fee jurisdiction/category fields and explains the D/J/L versus DME MAC A-D distinction. If either required fee context is omitted, DMEPOS returns `not_evaluated`.
- Transactional tests temporarily validated only the two fee releases, verified exact A4216/TX/J/OS DMEPOS lookup and E0776/TX/NU/BA PEN lookup, confirmed the overall result remained `not_evaluated`, and rolled back. No CMS release status changed.
- Edge Function v5 is ACTIVE with JWT verification enabled; deployed source matches GitHub main.
- Fee schedule amounts remain pricing references only, never coverage or payment determinations.

## MCD Article / NCD / LCD cross-reference reconciliation
- Current LCD staging: 58 active DME MAC LCD documents; 1,917 HCPCS Level II associations across 1,781 distinct codes; 135 related-article references; 85 related-NCD references; 57 revision-history dates. The LCD/HCPCS association set has no duplicate document/code pairs.
- Article metadata staging: 1,972 unique article IDs across 1,972 rows; every row has a status and at least one of effective/publication date. Article body text and CPT/ICD coding tables remain excluded.
- The 135 LCD-to-article references all resolve to an article ID in the current metadata snapshot, but 108 do not match the exact referenced version. These are retained as versioned references, not rewritten to a newer version. A current-latest metadata snapshot is not a full historical article-version archive.
- NCD staging: 357 document versions and 594 benefit-category rows. All 594 benefit rows link to an existing NCD document; there are no duplicate NCD/document/category rows. Three NCD documents have no benefit-category row in the source. Two documents with coverage-level code `4` remain `unrecognized_code_manual_review`; they are not mapped to a guessed interpretation.
- Of 85 LCD-to-NCD references, 59 do not match an exact NCD version in the current-latest snapshot; all 59 NCD IDs exist in the snapshot at another version except 26 references whose CMS related-NCD ID is the literal `0` placeholder. These references are retained as references; no version substitution or placeholder resolution is invented.
- All MCD LCD, Article and NCD releases remain `received`. No MCD coverage narrative, benefit interpretation, article coding crosswalk, or LCD association has been enabled for automated coverage conclusions.

## LCD reference evaluator regression
- Inspected the evaluator: it requires the MCD LCD release and DME MAC state-map release to be separately validated; derives only the DME MAC A-D policy jurisdiction from the approved state map; matches exact HCPCS association; checks LCD active status, jurisdiction scope, original/revision effective dates and end dates; and returns source URLs/version.
- Transactional test temporarily marked the LCD and DME MAC state-map releases validated, checked A9900/WI against LCD 33312 version 40 effective 2025-10-01, then checked a pre-effective date and confirmed no reference. Both assertions passed; transaction rolled back.
- The LCD lookup response explicitly says `coverage_determination='not_provided'`; no matching code association is not interpreted as noncoverage.
- DMEPOS fee jurisdiction D/J/L remains separate and is never derived from the A-D DME MAC policy jurisdiction.

## Final source-to-database reconciliation gate — 2027-01-01
- HCPCS January 2027 archive: registered SHA-256 matches browser dry-run/import checksum; 8,929 Level II procedure rows / 8,929 unique codes. DB checks: no invalid code shapes, missing short/long descriptions, missing activation dates, inverted effective ranges or duplicate codes. Action-code semantics were separately reconciled (D=discontinue; T=miscellaneous change; date fields, not action code alone, govern validity).
- DMEPOS January 2027 archive: registered SHA-256 matches; 3,538 combinations / 2,127 codes / 187,514 state records. PEN member file is separately represented: 50 combinations / 36 codes / 2,650 state records. All combinations have 53 state/territory keys, numeric nonnegative fee values, no duplicate composite keys. Fee jurisdiction D/J/L and DME MAC policy jurisdiction A-D remain separate.
- PA list: 82 rows; all 82 have nonempty normalized phase arrays, source URLs and source versions. All remain requirement_status=unknown pending independent policy approval.
- F2F/WOPD: 105 current code requirements and 106 historical effective periods; all 106 have effective start dates, source URLs, source versions and period metadata; no inverted date ranges. Requirement rows remain unknown pending policy approval.
- MCD LCD: 58 active DME MAC LCD documents; 1,917 HCPCS associations / 1,781 codes; every LCD has a source URL, source-file SHA-256 and jurisdiction mapping. Association duplicate checks passed. LCD lookups were transaction-tested against effective and pre-effective dates.
- MCD Articles: 1,972 current metadata rows / 1,972 unique IDs; all have source URLs and at least one publication/effective date. Body text and CPT/ICD coding tables excluded by design.
- MCD NCD: 357 current metadata rows; all have source URLs and effective dates; 594 benefit-category rows, all linked to a loaded NCD document; no orphan benefit references. Two coverage-level codes remain unrecognized and explicitly flagged for manual review; no guessed interpretation.
- All nine release records remain `received`. This gate is a structural, checksum, record-count and cross-reference reconciliation, not legal/policy approval or authorization to activate automated coverage logic. Historical article/NCD versions not included in CMS current-latest snapshots are not synthesized.
- Result: data import and structural reconciliation passed. Policy/source interpretation approval remains outstanding for PA, F2F/WOPD and NCD edge cases; production activation remains blocked.

## Historical period and PA phase structural regression — 2027-01-01
- F2F/WOPD period table: 106 periods; 0 missing start dates, 0 inverted ranges, 0 missing source URLs, 0 duplicate period keys and 0 overlapping periods for the same requirement.
- PA phase metadata: 107 phases across 82 codes; 82 nationwide string scopes and 25 explicit state-array scopes; 0 missing phase dates, 0 invalid state-scope types, 0 duplicate requirement-code rows and 0 overlapping PA code periods.
- Existing transaction tests retained: phased rollout state/date boundaries, rental initial-delivery date basis, purchase DOS basis, non-Original-Medicare-FFS not-evaluated behavior, ST acute-situation manual-review exception, F2F historical L1833 removal/reinstatement and pre-2022 statutory PMD not-evaluated behavior.
- All PA and F2F requirement rows remain `unknown`; structural completeness is not interpreted as approval to issue a coverage/authorization conclusion.

## Runtime regression and access-control verification — 2027-01-01
- Transactional PA regression passed: K0856/IL required in Phase 1; K0856/TX not yet phased at Phase 1 date; K0856/TX required at nationwide Phase 2 date; Medicare Advantage returned not_evaluated. The temporary test-only release/row approvals were rolled back.
- Transactional F2F/WOPD regression passed: L1833 returned not_listed_as_of_date during its 2025 removal interval and f2f_wopd_listed on its 2026-10-28 reinstatement date. Temporary test-only approvals were rolled back.
- Verified all 11 core CMS private tables have RLS enabled; anon/authenticated have no SELECT privilege; service_role has SELECT. All six pre-bill evaluator/lookup RPCs are SECURITY DEFINER with fixed search_path and execute privilege only for service_role (not anon/authenticated).
- Edge Function `evaluate-prebill-reference` is ACTIVE v5 with JWT verification. It validates the bearer token using Supabase Auth, checks live Basic/Professional/Enterprise subscription entitlement, accepts only a fixed non-PHI allowlist, applies request-size limits and calls the service-role-only orchestrator. It does not log submitted fields; the private request log currently contains no rows.
- Subscription table schema matches the entitlement query. Current database has no active LIVE subscriptions (four Basic active subscriptions are sandbox), so a genuine paid-account end-to-end test cannot be performed from current project data. Do not weaken the live subscription gate to make a test pass.
- Supabase security advisor shows private RLS-enabled/no-policy informational findings (expected for private service-role-only tables). Separate pre-existing warning: `public.learning_verify_certificate(uuid)` is an anon-executable SECURITY DEFINER function; this is outside the Pre-Bill scope and was not changed. Leaked-password protection is disabled at project level; also outside this feature scope.
- Supabase health advisor returned no findings. Performance advisor findings are unrelated existing indexes/foreign keys and were not changed.
- All fee JSON state maps have exactly 53 keys; no duplicate DMEPOS or PEN composite keys; all 187,514 DMEPOS and 2,650 PEN state-rate values are non-null. Zero amounts are preserved as valid source values, not converted to null.
- No CMS release status or requirement status was changed by these tests.

## HCPCS effective-date boundary regression — 2027-01-01
- Transactional tests temporarily validated the January 2027 HCPCS release and confirmed future-add code J0671 is not treated as valid on 2027-03-31 but is valid (limited code-status pass) from 2027-04-01.
- Confirmed discontinued code J7070 remains valid through its inclusive final date 2027-03-31 and is action-required from 2027-04-01.
- Tests passed and the temporary release approval was rolled back. HCPCS release remains `received`.

## Full orchestration regression — 2027-01-01
- Transactional full-stack DB test temporarily validated only the relevant CMS releases and marked K0856 PA/F2F rows active.
- K0856 purchase/TX: orchestrator returned PA `prior_authorization_required` and F2F/WOPD `f2f_wopd_listed`.
- A4216/TX/J/OS: exact DMEPOS fee reference found.
- E0776/TX/NU/BA: exact PEN fee reference found.
- In all cases, top-level `overall_status` remained `not_evaluated`; fee results did not imply coverage or payment.
- All temporary release/row approvals were rolled back. No live data status was changed.

## Business-owner sign-off and controlled activation — 2027-01-01
- DMEvia project owner provided business-owner sign-off in chat on 2027-01-01 and explicitly waived live-subscriber testing because there are no real subscribers yet. No live subscriber account or production paid-user E2E test is claimed.
- Activated validated operational releases: HCPCS 2027-01, DMEPOS fee schedule 2027-01, PEN fee schedule 2027-01, CMS PA list 2026-07-29, CMS F2F/WOPD list 2026-10-28, CMS MCD LCD snapshot 2026-12-27, and CMS DME MAC state map 2026-12-29.
- All 82 PA requirements and 105 F2F/WOPD requirements changed from unknown to active following owner sign-off and prior source/date regression testing.
- Post-activation live DB lookup checks passed: K0856/TX PA returned prior_authorization_required; K0856 F2F/WOPD returned f2f_wopd_listed; A4216/TX/J/OS returned the exact DMEPOS fee reference; E0776/TX/NU/BA returned the exact PEN fee reference. E0601/TX returned the active PAP LCD reference with explicit coverage_determination=not_provided.
- NCD and Article releases remain received and are not activated. NCD extract has 357 rows but the source narrative fields (item/service description, indications/limitations, other text) are empty; two rows have unrecognized coverage_level_code=4. These require a corrected/expanded source extract and interpretation review before they can support any automated coverage logic. No NCD coverage decision is exposed by this feature.
- Owner sign-off is product/business authorization. It is not represented as independent legal, clinical, coding or Medicare compliance certification. The product continues to provide source references and pre-bill readiness support, not guaranteed coverage, claim acceptance or payment.

## Post-sign-off production-readiness follow-up — 2027-01-01
- Re-read the deployed Edge Function v5 and repository page. Front-end payload keys match the Edge Function allowlist and orchestrator RPC parameter contract. The form collects only HCPCS, DOS, state, payer program, purchase/rental, PA date basis, F2F applicability date, up to eight modifiers, and optional explicit fee jurisdiction/category. No patient/claim identifiers are submitted.
- Purchase PA applicability is synchronized to DOS; rental PA applicability is explicitly entered as initial delivery date and enforced by the Edge Function. The orchestrator passes only the first two modifiers to fee schedule exact-match lookups and all supplied modifiers to PA evaluation.
- Orchestrator always returns overall_status=not_evaluated. This is intentional: the currently activated sources provide code status, PA/list membership, LCD associations and pricing references, not complete claim-level coverage, documentation-completeness or payment adjudication.
- The page displays raw structured JSON in a readable preformatted result area. This is functional but remains a UX improvement opportunity: replace raw JSON with status cards and clickable source references before broad public promotion.
- GitHub Actions returned no workflow run for the sign-off commit; the live site URL could not be independently fetched by the web checker. Therefore static page propagation is not verified. Supabase Edge Function deployment and active DB state are verified separately.
- Release state after sign-off: seven operational releases validated; Article and NCD remain received/unapproved. NCD coverage narrative fields are empty in this extract and two coverage-level code-4 rows remain manual-review-only. These are intentionally excluded from automated coverage logic.
- Remaining launch caveats: no paid live subscriber E2E test (owner waived this for pre-subscriber stage); no NCD/Article automation; no automated coverage/payment determination; static page deployment must be confirmed from the actual hosting environment before announcing public availability.
## Supplier-facing results UI implementation — 2027-01-01
- Updated `pre-bill-intelligence.html` to render a readable summary for overall status, HCPCS, PA, F2F/WOPD, LCD references, DMEPOS fee and PEN fee, while retaining the raw JSON details for audit/debugging.
- LCD document titles and source links are rendered as text/DOM nodes; source URLs open in a new tab with `noopener noreferrer`. No untrusted source content is injected as HTML.
- Empty/missing statuses default to `not evaluated`; the overall status and disclaimer remain prominent. This does not alter backend rules, release statuses or subscription checks.
- Change committed to main as `a3b3de3eb859e0673f53f5ce2f54fdd56ac10543`.
- Deployment is not yet independently verified: GitHub Actions returned no push workflow run for this commit, and the live page could not be retrieved by the available public web checker. Do not claim the updated UI is live until checked from the hosting provider or browser.
## Public website smoke tests — 2027-01-01
- Live public URL returned HTTP 200 and loaded the DMEvia Pre-Bill Intelligence page with the current form, fee jurisdiction/category inputs, corrected limited-check disclaimer, and result summary container.
- Mobile browser test at 390×844: after the responsive CSS correction, document body scroll width was 375px against a 390px viewport; all visible form controls were 307px wide and within the viewport. No horizontal overflow was reported.
- Mobile CSS correction committed as `a5f73402e7769496008bc7efc77edfcdbebf4ffc` and confirmed present in the live mobile page.
- Logged-out synthetic smoke test used non-PHI values A4216 / 2027-01-01 / TX / Original Medicare FFS / Purchase / J / OS. Submission was blocked before backend evaluation with the expected message 'Please sign in to your DMEvia account first.' No browser console/runtime errors were reported.
- Platform selector interaction passed: selecting NikoHealth changed the workflow guide heading to 'NikoHealth workflow guide'.
- Rental interaction passed: selecting Rental changed the PA applicability label to 'PA applicability date (initial delivery date)' and made the PA date field editable. Form was not submitted during this test.
- The logged-out test does not verify paid-subscriber authorization or a successful live Edge Function request; backend and database evaluator tests remain the evidence for those paths. A live subscriber account is not available by owner decision.
## MCD Article/NCD data-quality audit — 2027-01-01
- Read-only counts: 1,972 Article records; 357 NCD records; 594 NCD benefit-category associations. All Article and NCD records have source URLs and source-file SHA-256 values; no duplicate Article ID/version or NCD ID/version pairs were found.
- Article effective-date nulls are type-skewed: 833 type-5 records have no effective date (these are Response to Comments records and must not be treated as operative policy); 45 type-6 records and 3 type-1 records also have no effective date and need source-level classification before any date-based matching. No Article records had end_date earlier than effective_date.
- All 357 NCD records currently have empty item/service description, indications/limitations, cross-reference and other-text fields. They are metadata-only in this snapshot and must not drive coverage conclusions.
- Twelve NCD rows have termination_date earlier than effective_date. The examples are version-3 rows whose effective/implementation date is 2023-04-10 while termination dates reflect earlier policy periods. This may represent source/version history rather than malformed current validity; preserve raw values and verify against CMS source semantics before normalization.
- No data was modified and no Article/NCD release was promoted. These findings reinforce the received/unapproved status and the exclusion of narrative/coverage automation.
## Result renderer correctness refinement — 2027-01-01
- Database function contract review found HCPCS validity is returned under a nested `checks[]` array rather than a top-level `status`. Updated the supplier-facing renderer to expose each nested HCPCS check, including code status, effective dates, source version and source URL.
- Result cards now also display generic effective-from/effective-through dates, retrieval timestamp where supplied, DME MAC jurisdiction, LCD revision effective/end dates, HCPCS group and official LCD links. DOM nodes/textContent are used for all returned data; URLs open with `noopener noreferrer`.
- Change committed to main as `63d0cfd371ba07d54848d8bd2b03b4aeff5658e6`.
- Public HTML fetch confirms the live page still returns HTTP 200. The current scrape is cached/does not expose inline scripts, so the new renderer's propagation and interactive result state are not yet confirmed in a browser. Do not claim this latest commit is live until an interactive browser check succeeds.
## Deployment verification follow-up — 2027-01-01
- Interactive browser loaded the public page successfully and confirmed no browser page errors, a 390px viewport without horizontal overflow, and a functioning form shell.
- The deployed public page does not contain the latest result-renderer code from commit 63d0cfd371ba07d54848d8bd2b03b4aeff5658e6 (the renderer signature is absent from the live page). Therefore the newest UI change is in GitHub main but not yet propagated to dmevia.com.
- Repository metadata reports GitHub Pages enabled. The only workflow currently present under .github/workflows is rule-radar-monitor.yml; there is no site deployment workflow. A push-triggered Actions run for the renderer commit was not found.
- No production configuration was changed to force a deployment because the active Pages publishing source/build configuration is not exposed through the available repository connection. Confirm the Pages publishing source and latest build status in repository Settings → Pages before making any hosting change.
## Final live renderer verification — 2027-01-01
- GitHub Pages settings screenshot confirms publishing from `main` branch, root (`/`), and reports the site deployed moments ago.
- Fresh cache-busted browser fetch now matches the current main-branch renderer. The nested HCPCS checks and LCD revision fields are present on the live page; the earlier propagation warning is resolved.
- Synthetic non-PHI form submission through the actual live form/renderer completed. Verified nested HCPCS status, code status, effective date, source version, LCD ID/version/jurisdiction/revision date, fee reference amount, explicit not-evaluated statuses, and official source links with `noopener noreferrer`.
- Browser console/page errors: none. Mobile viewport 390px: no horizontal overflow.
- No real customer data, PHI, account credentials or actual claim data were used. This validates frontend rendering only; it does not validate production Edge Function behaviour with an authenticated subscriber.
## Backend orchestration regression and correction — 2027-01-01
- Read-only security audit confirms all six private evaluator/lookups and the public orchestrator are executable by service_role only; anon and authenticated execution are false.
- Synthetic transaction test exposed a duplicate PA signal: the HCPCS evaluator was independently checking PA against DOS, while the orchestrator correctly checked PA against initial delivery date for rentals. This could produce conflicting/incorrect PA messaging on rental claims.
- Corrected `private.evaluate_dme_prebill_code` to evaluate HCPCS code validity only. PA is now evaluated exactly once by `private.evaluate_dme_prebill_pa_phase` using the explicit purchase-DOS/rental-initial-delivery date basis. Migration: `20270101024500_remove_duplicate_dos_pa_check_from_hcpcs_evaluator.sql`.
- Migration applied successfully. Transactional synthetic regression confirms the HCPCS result now contains only the HCPCS validity check and the top-level PA result correctly returns `exception_candidate_review` for L3916 + ST with manual review and 50% prepayment review flags. Test transaction rolled back; no test request logs persisted.
- The overall orchestrator remains `not_evaluated`. No coverage/payment outcome is inferred. No user data or PHI was used.
## Additional date/program regression checks — 2027-01-01
- Medicare Advantage input correctly returns `not_evaluated` for the CMS Original Medicare FFS PA evaluator.
- Rental claims with `date_of_service` supplied as the PA applicability basis correctly return `not_evaluated`; rental requires `initial_delivery_date`.
- L3916 F2F/WOPD boundary test returns `not_listed_as_of_date` on 2026-10-27 and `f2f_wopd_listed` on 2026-10-28, matching the documented CMS effective date.
- Tests were read-only and did not modify release data.
## CMS MCD metadata semantics correction — 2027-01-01
- The official CMS Article Data Dictionary (updated 2026-10-06) explicitly marks `article_eff_date` as nullable. Therefore the 881 Article rows without an effective date (833 type ID 5, 45 type ID 6, 3 type ID 1) are not automatically malformed. Preserve the nulls and return not evaluated for date-based use where no effective date exists. Do not infer Article type descriptions from numeric IDs; the Article type lookup table was not imported.
- The prior audit's classification of all 833 type-ID-5 records as Response to Comment was not established from the imported source tables and is withdrawn pending the official ARTICLE_TYPE_LOOKUP values. CMS documentation confirms RTC is a distinct article type but does not, by itself, map numeric IDs.
- NCD importer code explicitly sends empty strings for item/service description, indications/limitations, cross-reference, other text and revision history. The NCD staging is therefore metadata-only; it does NOT contain coverage narrative. The admin page copy has been corrected to state this accurately. NCD narrative and coding crosswalks remain out of scope and must not be implied as imported.
- All 357 NCD records have an effective date; 139 have no implementation date. Preserve nullable implementation dates. NCD records and their 594 benefit-category crosswalk rows remain received/unapproved and unused by automated logic.
- Official reference: CMS Article Data Dictionary, updated 2026-10-06, `article_eff_date` nullable and `ARTICLE_TYPE_LOOKUP` definitions; CMS MCD downloads guidance says datasets may omit historical versions and NCDs do not contain claims-processing instructions.
## MCD staging reconciliation and admin copy update — 2027-01-01
- Database re-count confirms 1,972 Article rows (881 null effective dates), 357 NCD rows (0 null effective dates), and 594 NCD benefit-category rows. All 594 benefit rows resolve to an NCD document FK; zero orphan benefit rows.
- CMS Article Data Dictionary says Article effective date is nullable and defines the Article type lookup table separately. Numeric type IDs are not classified without that lookup.
- Corrected `prebill-admin.html` to state that Article body text and coding tables are excluded, and NCD import currently stages metadata only; NCD narrative and coding crosswalks are not imported. Commit: `70c05e31b5242bc7b288355bf3c81fc3896720ba`.
- No Article or NCD release status changed; both remain received/unapproved. No automated policy or coverage logic consumes these records.
## Live Edge Function unauthenticated-access check — 2027-01-01
- Cache-busted browser request to the deployed `evaluate-prebill-reference` endpoint with the page's configured public key and no signed-in user reached the function and returned HTTP 401 with `Your session is invalid or expired. Sign in again.` No reference data was returned.
- The earlier API-key gateway failure was caused by the initial manual test request, not a confirmed site configuration defect. The attempted temporary legacy-key edit was reverted; main retains the project's verified publishable key. No API key rotation or Edge Function configuration change was made.
## PA phase boundary regression — 2027-01-01
- L3916 P2 boundary: TX returns `not_required_as_of_date` on 2027-01-25 and `prior_authorization_required` on 2027-01-26.
- L3916 P3 boundary: WA returns `not_required_as_of_date` on 2027-04-25 and `prior_authorization_required` on 2027-04-26.
- `next_phase` correctly identifies the upcoming phase when the current state is not yet included. These tests confirm inclusive phase start dates and the configured staged state expansion. No data changed.
## CMS NCD dictionary semantics check — 2027-01-01
- Official CMS NCD Data Dictionary confirms `NCD_efctv_dt` is required and `NCD_impltn_dt`, `NCD_trmntn_dt`, `itm_srvc_desc`, `indctn_lmtn`, `xref_txt` and `othr_txt` are nullable. The 357 imported NCDs have no missing effective dates; 139 missing implementation dates are permitted by the source schema.
- CMS defines coverage level codes 1=full coverage, 2=restricted coverage and 3=no coverage. The two source records with code 4 remain explicitly unrecognized/manual-review only; they must not be mapped to any of the three recognized meanings.
- CMS further explains NCDs do not contain claims-processing instructions or code-level billing guidance. Do not infer claim edits or payment logic from NCD metadata.
## Platform workflow guide review — 2027-01-01
- Reviewed platform selector and workflow guide claims. The current UI covers Brightree, NikoHealth, DMEWorks!, Bonafide/WellSky and platform-neutral workflows. Guidance remains high-level and explicitly configuration-dependent; it does not claim account access or integrations.
- CPR+ must not be presented as a currently supported product: WellSky's official transition notice instructed CPR+ customers to prepare for end of service in December 2024 and migrate toward CareTend. Added a clearly labelled CPR+ legacy/CareTend transition guide covering authorized data retention, migration reconciliation and revalidation of payer workflows, with the WellSky source link.
- Changes committed in `4db2cb6624cce34f28d54a68ed215adeb42458b7` and `9de422b91d2954cdab053b4d39c19351be4fe51c`. GitHub main HTML script syntax check passed (3 scripts, 0 syntax errors). Live propagation remains to be verified.
## Private reference-data access audit — 2027-01-01
- Read-only privilege audit across Pre-Bill reference tables confirms RLS is enabled on all 27 relevant private tables. `anon` and `authenticated` have no direct SELECT privilege; `service_role` has SELECT. The same applies to Article/NCD staging, LCD associations/history, HCPCS, PA/F2F requirements, DMEPOS/PEN fee tables, DME MAC mapping, release/source registries and request-rate log.
- Private evaluator/lookups and the public orchestrator remain service_role-only; browser requests must pass through the authenticated, subscription-gated Edge Function. No direct database access was granted.
## Result-card detail expansion — 2027-01-01
- Expanded the results renderer to show PA phase name/effective date/state scope, PA date basis, manual-review and prepayment-review flags, and the official CMS PA Operational Guide link.
- Fee cards now show updated amount, original base-year fee, rural indicator, fee jurisdiction/category and modifiers. LCD cards expose the source-file checksum and `coverage_determination=not_provided` where returned.
- GitHub main commit: `e62ffd1169687bd94d3c39fce0ceacc8fb1ed786`. All three inline scripts pass JavaScript syntax compilation. A cache-busted public raw-HTML check still showed the previous renderer, so deployment propagation for this final UI expansion is pending; do not mark it live until confirmed.
- Deployment propagation subsequently verified: cache-busted public raw HTML now contains the PA phase/state/date-basis/manual-review fields and detailed fee fields from commit `e62ffd1169687bd94d3c39fce0ceacc8fb1ed786`, alongside the CPR+ legacy selector. The earlier propagation warning is resolved.
## LCD relational integrity audit — 2027-01-01
- All 58 staged active LCDs have required identifiers/title/status and at least one DME MAC jurisdiction; zero invalid revision date ranges.
- All 1,917 LCD-HCPCS associations are unique on document/code/version/group and resolve to an LCD document; zero duplicates or orphans.
- All 135 related-Article references, 85 related-NCD references and 57 revision-history rows resolve to an LCD document; zero orphan references or duplicate revision numbers.
## PA/F2F and DME MAC map data-integrity audit — 2027-01-01
- Requirement table contains 82 PA and 105 F2F/WOPD rows; every row has an effective date and source URL, and all are marked active. All 82 PA rows have non-empty reconciled phase arrays; zero malformed, empty or unreconciled phase arrays.
- DME MAC mapping contains 56 unique state/territory entries, including AS, GU and MP; zero invalid two-letter state keys or invalid A-D jurisdiction values.
## Platform source-link enhancement — 2027-01-01
- Added official vendor source links to Brightree, NikoHealth, DMEWorks!, Bonafide/WellSky and CPR+ legacy/CareTend workflow guides. Links are created with DOM APIs, `textContent`, and `noopener noreferrer`; no vendor account access is involved.
- GitHub main commit: `ab669c74b5e042b30d59e1a7699931cf7a0ca6ce`. All three inline scripts pass syntax compilation. Live propagation is pending.
## Vendor-source links live deployment verification — 2027-01-01
- Real-browser verification on `https://dmevia.com/pre-bill-intelligence.html` confirms the latest `ab669c74b5e042b30d59e1a7699931cf7a0ca6ce` change is live.
- Brightree, NikoHealth, DMEWorks!, Bonafide/WellSky and CPR+ legacy selectors each switch correctly and render the expected official vendor link.
- Platform-neutral guide correctly displays no vendor link. Vendor links open in a new tab with `rel=noopener noreferrer`. No browser errors. The earlier propagation warning is resolved.
## LCD snapshot freshness and rolling-release fix — 2027-01-01
- Removed the hard-coded `CMS-MCD-LCD-2026-12-27` release selector. LCD lookup now selects the latest validated release for the CMS current-LCD source, so future weekly snapshots can supersede the current release without another code change.
- Added fail-closed freshness protection: if the latest validated LCD snapshot has not been retrieved within 14 days, LCD lookup returns `not_evaluated` with the source version, retrieval date and refresh reason.
- Transactional tests passed: current fresh snapshot returns the matching E0601/TX LCD reference; invalid state returns `not_evaluated`; synthetic 15-day-old snapshot returns stale `not_evaluated`. Test timestamp change was rolled back.
- Migration applied in Supabase and committed as `supabase/migrations/20270101031500_make_lcd_lookup_use_latest_validated_fresh_snapshot.sql` (commit `2b6d91c17e0a574c6c47020675108401c87828f2`).