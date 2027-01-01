# DMEvia Pre-Bill CMS Data Validation Report

**Date:** 2027-01-01  
**Environment:** Supabase production project `bqdixzojehjsrjjasudd`  
**Repository:** `illusionarshad/dmevia-v2`  
**Scope:** January 2027 CMS HCPCS, DMEPOS fee schedule, PEN fee schedule, PA list and F2F/WOPD list.

## Executive status

The January 2027 HCPCS, DMEPOS and PEN datasets are imported and passed the database integrity checks recorded below. The PA and F2F/WOPD staged lists also passed structural and date-period checks.

**No release has been promoted to `validated`.** All five releases remain `received`; production evaluators and fee lookups correctly return `not_evaluated` until an explicit validation/approval process is completed.

## 1. Imported source datasets

| Dataset | Imported combinations/records | Distinct HCPCS codes | State rows |
|---|---:|---:|---:|
| CMS HCPCS Level II, January 2027 | 8,929 procedure records | 8,929 | — |
| CMS DMEPOS fee schedule, January 2027 | 3,538 fee combinations | 2,127 | 187,514 |
| CMS PEN fee schedule, January 2027 | 50 fee combinations | 36 | 2,650 |

### Source checksums

- HCPCS ZIP SHA-256: `3431c598c98c8a0821c15e1eb558f4db5dc6adbb9a4382e7a5d1e389bf2106dd`
- DMEPOS/PEN archive SHA-256: `8ee53451f4021fa131df09c504d71b97a5b3eff8b95735779adad8e5dd1a0a5c`

CMS identifies the January 2027 Alpha-Numeric HCPCS ZIP as the official quarterly update. CMS identifies DME27-A as the January 2027 DMEPOS Fee Schedule. CMS Change Request 14697 states the CY 2027 fee schedule update is effective January 1, 2027, and explicitly includes the separate PEN fee schedule file.

## 2. Database integrity results

### HCPCS

- 8,929 rows and 8,929 distinct codes.
- All imported codes match the Level II pattern: one letter followed by four digits.
- No missing short descriptions, action codes or code-status values.
- No inverted effective date intervals.
- 1,364 rows have termination dates; date-based status classification was checked separately from action-code meaning.
- Five discontinued-action records have a last usable date of 2027-03-31 and remain date-valid on 2027-01-01. The termination date is treated as inclusive.
- 37 additional discontinued-action records terminate on 2026-12-31.
- Action code `T` is treated as miscellaneous change, not termination.
- Four newly added codes have future effective dates of 2027-04-01.

The importer was hardened to enforce the strict Level II code pattern and to reject a duplicate/missing HCPCS uniqueness count before import. Git commit: `a9ff61f308162875dd13aceb751ddc09c23466a4`. Supabase Edge Function `ingest-cms-prebill-reference` is active at version 5 with JWT verification enabled.

### DMEPOS fee schedule

- 3,538 fee combinations; 2,127 distinct HCPCS codes.
- All fee schedule codes match a code in the imported January 2027 HCPCS release.
- No duplicate composite fee combinations.
- Every combination has 53 state/territory keys.
- All combinations use the same complete state/territory key set.
- No invalid state-key formats.
- All 187,514 state-level updated fee amounts and base-year fee values are numeric and populated.
- No negative ceiling/floor values or inverted floor/ceiling pairs.
- Jurisdiction values are limited to D, J and L; category values are retained as supplied by CMS.
- The top-level rural indicator is blank in the source rows; state-level rural indicators are preserved in the nested state rates. No unrecognized rural indicator values were found.

### PEN fee schedule

- 50 HCPCS/modifier combinations; 36 distinct HCPCS codes.
- All PEN codes match the imported January 2027 HCPCS release.
- No duplicate code/modifier combinations.
- Every combination has 53 state/territory keys, with the same complete key set.
- All 2,650 state-level updated fee amounts and original base-year fee values are numeric and populated.
- Rural indicators are preserved per state; values are blank or R.
- PEN remains a separate dataset. No DMEPOS jurisdiction or category has been fabricated for PEN rows.

Fee schedule amounts are pricing references only. They do not establish coverage, medical necessity, authorization, claim acceptance or payment.

## 3. PA and F2F/WOPD reference lists

### Prior Authorization

- 82 code records.
- All 82 have reconciled phase metadata and source citations.
- 19 codes have multiple phases.
- All phase metadata uses the CMS operational guide source/version.
- Phase state/date logic remains separate from the overall CMS list membership.
- Rental-series applicability requires the initial delivery date; purchase applicability uses date of service.
- Non-Original-Medicare-FFS programs are not evaluated by this CMS FFS PA evaluator.
- The ST modifier exception is a manual-review candidate and does not automatically clear PA.

### Face-to-Face / Written Order Prior to Delivery

- 105 current code records.
- 106 historical effective periods, preserving L1833's removal and reinstatement history.
- 46 periods are marked statutory PMD.
- No invalid or overlapping effective periods were found.
- All 106 periods have source reference, source URL and source version.
- Historical pre-2022 statutory PMD checks remain fail-closed pending a separate historical statutory rule.

## 4. Fail-closed evaluator smoke tests

With all releases still in `received` state, live database smoke tests were run for:

- HCPCS code/date check.
- PA phase check.
- F2F/WOPD membership check.
- DMEPOS fee lookup.
- PEN fee lookup.

All five returned `not_evaluated` with the reason that the corresponding CMS release is not yet validated. This is the expected safe behavior.

Private evaluator and fee lookup functions were checked for grants:
- `anon`: no execute.
- `authenticated`: no execute.
- `service_role`: execute permitted.

## 5. Remaining validation gates

The following must be completed before any release is promoted:

1. Independently reconcile parsed HCPCS records and date fields against the CMS archive record layout and selected source records.
2. Reconcile DMEPOS and PEN state-level fee values against the official source files, including representative code/modifier/state samples.
3. Validate all CMS state-to-DME MAC jurisdiction relationships from an authoritative source; do not infer jurisdiction from state or supplier location.
4. Add/validate LCD, policy article and Standard Documentation Requirements matching before any broad coverage-oriented result is produced.
5. Build and test a single orchestration layer that supplies payer/program, claim type, state, modifier, rental/purchase, initial delivery, order and encounter dates explicitly. Missing required context must remain `not_evaluated`.
6. Perform regression tests for all date boundaries and source-release transitions.
7. Complete a separate review of the Supabase security warning for the existing public certificate-verification function; it is unrelated to the CMS imports and was not changed in this validation pass.

## 6. Production safety

- No CMS release was promoted to `validated`.
- No automated claim adjudication, coverage determination or payment guarantee is enabled.
- No patient PHI is requested or required by the initial product workflow.
- No jurisdiction, payer policy or missing requirement is guessed.
- All source and effective-date details must remain visible with every evaluated result.

## Official source references

- CMS HCPCS Quarterly Update: https://www.cms.gov/medicare/coding-billing/healthcare-common-procedure-system/quarterly-update
- CMS DMEPOS Fee Schedule Files: https://www.cms.gov/medicare/payment/fee-schedules/dmepos/dmepos-fee-schedule
- CMS DME27-A (January 2027): https://www.cms.gov/medicare/payment/fee-schedules/dmepos/dmepos-fee-schedule/dme27
- CMS Change Request 14697 (CY 2027 DMEPOS and PEN update): https://www.cms.gov/files/document/mm-14697-dmepos-fee-schedule-cy-2027-update.pdf
- CMS DMEPOS PA required list: https://www.cms.gov/research-statistics-data-and-systems/monitoring-programs/medicare-ffs-compliance-programs/dmepos/downloads/dmepos_pa_required-prior-authorization-list.pdf
- CMS DMEPOS PA Operational Guide: https://www.cms.gov/research-statistics-data-and-systems/monitoring-programs/medicare-ffs-compliance-programs/dmepos/downloads/operational-guide-for-dmepos-pa-current.pdf
- CMS F2F/WOPD list: https://www.cms.gov/files/document/required-face-face-encounter-written-order-prior-delivery-list.pdf


## 7. CMS DME MAC beneficiary-state mapping staged

The current CMS Local Coverage Determinations page (last modified 2026-12-29) lists DME MAC assignment by state/territory. CMS separately explains that DMEPOS claims are submitted to the DME MAC serving the beneficiary's permanent residence; this is not the supplier's location.

A new private snapshot was staged as `CMS-DME-MAC-STATE-MAP-2026-12-29`:

- 53 state/territory rows.
- 53 unique two-letter state/territory codes.
- Exact match to the 53 state/territory keys in the January 2027 DMEPOS fee schedule.
- Zero fee-schedule states missing a mapping; zero extra map states.
- Zero invalid jurisdiction values or missing source URLs.
- Distribution: A = 12, B = 7, C = 17, D = 17.
- Contractors are stored as CMS identifies them: Noridian for A/D and CGS for B/C.
- Release status remains `received`; the snapshot is not approved for operational use.

A private `lookup_dme_mac_jurisdiction` function was added. It requires `service_role`, checks the release is validated, and otherwise returns `not_evaluated`. Grants were verified: anon=false, authenticated=false, service_role=true. A smoke test confirmed the staged release currently returns `not_evaluated`, as intended.

**Important separation:** The DME MAC A/B/C/D assignment is a beneficiary-residence routing concept. It is not the same field as the D/J/L jurisdiction values in the DMEPOS fee schedule. Do not map or substitute one for the other.

Migration: `supabase/migrations/20270101020000_stage_cms_dme_mac_jurisdiction_map.sql`.

CMS references:
- Current state-to-MAC table: https://www.cms.gov/medicare/coverage/determination-process/local
- CMS DMEPOS geographic assignment rule: https://www.cms.gov/medicare/coding-billing/medicare-administrative-contractors-macs/provider-assignment


## 8. CMS Medicare Coverage Database (MCD) source discovery

The CMS MCD download page currently reports the weekly snapshot **data as of 2026-12-27, released 2026-12-31**. The current LCD and current Article ZIP exports are now registered in the private source registry and release ledger as staged source records only:

- `CMS-MCD-LCD-2026-12-27`
- `CMS-MCD-ARTICLE-2026-12-27`

No MCD archive has been downloaded, parsed, or imported yet. Both releases remain `received` with parser version `not_imported`.

Implementation findings from CMS:
- MCD local-coverage datasets refresh weekly on Thursdays.
- Current exports include the latest document version; older/retired history needs the separate current-and-retired exports or MCD Archive/API.
- DME MAC CPT/HCPCS references remain in LCDs; other code types (including ICD-10 and billing/revenue codes) are in Billing and Coding Articles.
- LCD attachments are not included in the bulk download.
- Some detailed Coverage API endpoints for LCDs/Articles require a license-agreement token. We must review and comply with the applicable terms before using those endpoints.
- CMS says DME coverage lookup is state-sensitive; the correct workflow is HCPCS + beneficiary state + matching DME MAC document, then inspect the document's Coding Information and coverage criteria. A document/code association alone is not a coverage determination.

Next implementation gate: inspect CMS data dictionaries and CSV structure, confirm license/terms, then design a versioned document-and-code relationship model that preserves document ID, revision, contractor/jurisdiction, effective dates, retirement dates, code/modifier relationships, and source provenance. Do not interpret free-text clinical criteria as deterministic rules without a separate validated rule extraction and clinical/policy review.

Official CMS references:
- MCD Downloads and data dates: https://www.cms.gov/medicare-coverage-database/downloads/downloads.aspx
- Coverage API documentation: https://api.coverage.cms.gov/docs/swagger/index.html
- CMS MCD help and resources: https://www.cms.gov/medicare-coverage-database/help/help-and-resources.aspx

- The lookup function also requires a claim-context date. It returns `not_evaluated` for dates before the 2026-12-29 snapshot and while the release is unapproved; it labels a future approved result as a snapshot mapping, not a historical applicability determination.
- Smoke tests passed for current-date fail-closed behavior, pre-snapshot historical-date rejection, and invalid-state rejection.


## 9. CMS MCD LCD model and CPT licensing boundary

The official CMS MCD Downloads page confirms the 2026-12-27 snapshot released 2026-12-31. The Current LCD export contains latest LCD versions, including In Effect, Future Effective or Retired versions; it does not contain older revision history. CMS states that DME MAC HCPCS codes remain in LCDs, while other code types (ICD-10, bill type and revenue codes) are generally in Billing and Coding Articles.

The CMS MCD download page also displays AMA CPT, ADA CDT and AHA UB-04 license terms. In particular, the CPT terms restrict commercial use absent an appropriate license. DMEvia must not ingest, reproduce, expose or generate CPT content without confirming the applicable commercial license. To avoid mixing licensed code content into the initial DME-specific product:

- Initial MCD scope is DME MAC LCD metadata plus **HCPCS Level II identifiers only** (strict one-letter/four-digit pattern).
- Exclude numeric CPT identifiers, CPT descriptions, CDT and UB-04 data.
- Do not import unrestricted Article bodies or CPT/HCPCS master description fields.
- Do not copy policy narrative into DMEvia until licensing and commercial-use rights are cleared.
- Article export remains registered for reference only; it is not part of the initial DME MAC HCPCS reference import because CMS locates DME MAC HCPCS in LCDs.

A private schema was added and applied:
- `private.dme_mcd_lcd_documents`: LCD identifier/version, title, status, effective dates, contractor identifiers/numbers, DME MAC jurisdiction, source checksum and provenance.
- `private.dme_mcd_lcd_hcpcs`: DME LCD-to-HCPCS Level II code associations and code effective dates only.
- `private.lookup_dme_mcd_lcd_references(code, beneficiary_state, DOS)`: service-role-only, requires validated LCD release and validated state-to-DME-MAC snapshot, applies dates, and returns document references only. It explicitly does not decide coverage. No match does not establish noncoverage.

Migration `20270101022000_add_mcd_dme_lcd_reference_model.sql` was applied successfully. Verification confirmed the evaluator fails closed with `not_evaluated` while the LCD release remains `received`. The evaluator's grants are service-role-only (anon=false, authenticated=false, service_role=true).

**Not yet done:** CMS LCD ZIP download, checksum pinning, CSV parsing, DME MAC LCD filtering, row import and source-level reconciliation. No MCD rows have been loaded and no release has been approved.

Official references:
- CMS MCD Downloads and licensing terms: https://www.cms.gov/medicare-coverage-database/downloads/downloads.aspx
- CMS LCD Data Dictionary: https://www.cms.gov/medicare-coverage-database/downloads/lcd%20data%20dictionary.pdf
- CMS Article Data Dictionary: https://www.cms.gov/medicare-coverage-database/downloads/article%20data%20dictionary.pdf


### LCD schema details verified against the CMS data dictionary

- LCD primary key: `lcd_id + lcd_version`.
- Final/retired status is represented by `status` (`A` approved, `R` retired); a non-null `display_id` identifies a Proposed LCD and is excluded from automated references.
- Document and revision dates are separate: `orig_det_eff_date`, `ent_det_end_date`, `rev_eff_date`, `rev_end_date`, and `date_retired`.
- `LCD_X_HCPC_CODE` joins by `lcd_id + lcd_version`; it contains a five-digit CPT/HCPCS identifier and separate description fields. The planned parser must select only identifiers matching `^[A-Z][0-9]{4}$` and must not persist `long_description`, `short_description`, or code-group paragraph text.
- `LCD_X_CONTRACTOR` joins by LCD ID/version and contractor ID/type/version. If more than one contractor is linked, CMS requires using `CONTRACTOR_JURISDICTION` rather than assuming the primary-jurisdiction field.
- Contractor identity/type and the DME MAC region must be reconciled from the contractor and contractor-type lookup tables. Never infer DME MAC identity from mailing address or supplier location.
- The dictionary is a technical schema guide, not itself evidence that an LCD's criteria are met.

This schema review confirms the safe narrow implementation: metadata and HCPCS Level II identifiers only; no CPT description fields, no article bodies, no clinical narrative, and no automated coverage verdict.


### MCD staging import controls and jurisdiction dependency correction

- Registered `CMS-MCD-LCD-2026-12-27` in the private release registry as `received`; the official snapshot metadata is 2026-12-27 data / 2026-12-31 release. No checksum is asserted before downloading the actual archive.
- Corrected the LCD lookup function to use the existing private `dme_dme_mac_jurisdictions` table and require its own validated release. This removes an earlier unresolved helper-function dependency. The current 53-state mapping release is still `received`, so lookup remains fail-closed.
- Added service-role-only batch RPCs for LCD document metadata (100 rows/batch) and HCPCS associations (500 rows/batch). HCPCS association RPC rejects numeric CPT identifiers and requires a CMS source URL.
- Transactional synthetic document and HCPCS association insertion test succeeded and was rolled back. No synthetic records remain.
- Function permissions remain service-role-only. The MCD release is still `received`; no source rows have been imported or approved.

Next ingestion stage must download the official nested ZIP, pin its SHA-256, inspect the CSV ZIP and exact table headers, and reconcile contractor types/jurisdictions before any rows are committed. It must exclude CPT descriptions and all code identifiers outside the HCPCS Level II pattern.


## 10. CMS MCD archive and association schema refinements

The live CMS MCD Downloads page was rechecked. It confirms:
- Current LCD export: approximately 40 MB, data as of 2026-12-27, released 2026-12-31.
- The archive contains an MDB, a separate CSV ZIP, Read Me and Data Dictionary.
- CSV files are one per Access table and include raw embedded HTML.
- Current LCD exports contain only the latest version of each document; older versions require the MCD Archive.
- CMS updates the datasets weekly on Thursdays.

The CMS LCD Data Dictionary was reviewed further. Two important implementation corrections were made:

1. LCD-to-HCPCS association rows do **not** provide code-effective and code-end dates. They provide `hcpc_code_version`, `hcpc_code_group`, `last_updated`, and `range`. The private association table and import RPC now preserve these actual source fields. The evaluator no longer treats the association's last-updated date as a code validity interval.
2. CMS explicitly instructs that when an LCD has multiple linked contractors, jurisdiction must be derived from `CONTRACTOR_JURISDICTION`; when it has one linked contractor, use `LCD_X_PRIMARY_JURISDICTION`. The DME contractor must be identified by contractor type and its DMERC region field, not contractor name or mailing address. This crosswalk is mandatory before a document can be treated as DME MAC-specific.

Migration `20270101025000_align_mcd_hcpcs_association_schema.sql` was applied successfully. The LCD reference function was retested and still returns `not_evaluated` while the LCD release is unvalidated. Lookup permissions remain anon=false, authenticated=false, service_role=true.

**Still pending:** The 40 MB CMS ZIP has not been downloaded in this runtime, its SHA-256 is not yet pinned, its nested CSV ZIP has not been parsed, and no LCD rows have been imported. No dataset is approved based on schema review alone.


## 11. Uploaded CMS Current LCD archive inspected and reconciled

The original user-uploaded `current_lcd.zip` was inspected without modifying it.

### Archive identity and contents

- Archive size: 33,352,339 bytes.
- SHA-256: `cbfd3be4479d30ebe92eccc1d0405ff5449e02e231a151e2599222aa05638587`.
- Matches the checksum pinned in the CMS MCD ingestion function.
- Outer archive contains `current_lcd.mdb`, `current_lcd_csv.zip`, the CMS LCD Data Dictionary PDF and `readme_first.txt`.
- Nested CSV archive contains the documented LCD, contractor, jurisdiction and HCPCS association tables.
- CSVs are comma-delimited with double-quote text qualifiers; CMS warns that text fields contain embedded HTML. The importer selects only required fields and discards policy narrative and code descriptions.

### Source-level DME MAC reconciliation

- CMS contractor lookup identifies exactly four active DME MAC contractors (contractor type 10 / subtype 4).
- The DME MAC region lookup maps them to Jurisdictions A, B, C and D.
- 63 current LCD versions are linked to DME MAC contractor records; 58 are active final LCDs and 5 are proposed.
- Every one of the 58 active DME MAC LCDs links all four current DME MAC contractor records.
- The 58 active DME MAC LCDs contain 1,917 HCPCS Level II associations across 1,781 distinct HCPCS codes.
- All 1,917 association identifiers match the strict HCPCS Level II pattern `^[A-Z][0-9]{4}$`.
- All association version/group fields are numeric; all range flags are `N`.
- No duplicate LCD/code/version/group associations were found.
- No invalid or inverted effective-date fields were found in the 58 active LCD records.
- Only identifiers and association metadata are retained; CMS code descriptions, LCD policy text and clinical narrative are excluded.

### Independent state-to-DME MAC cross-check

CMS `contractor_jurisdiction.csv` was joined to the four current DME MAC contractor records and their `dmerc_region_lookup` values. The resulting assignment was compared against the previously staged 53-state/territory map used by DMEvia:

- All 53 DMEPOS state/territory keys match exactly.
- Zero jurisdiction mismatches.
- CMS additionally lists AS, GU and CNMI for DME MAC D, which are not keys in the January 2027 DMEPOS fee schedule. These three extra CMS jurisdictions are not inserted into the 53-key fee-state mapping.
- The existing DME MAC snapshot remains `received` pending formal approval; this independent cross-check is recorded as validation evidence, not an approval.

### Ingestion implementation

- Added the `mcd_lcd` dataset mode to `ingest-cms-prebill-reference`.
- The function downloads the official CMS archive, verifies the exact SHA-256, extracts only the nested CSV archive and required tables, validates contractor type and DME MAC regions, filters active DME MAC LCDs, and imports metadata plus HCPCS Level II associations in bounded batches.
- Added an RPC to register the verified archive checksum and exact expected source counts before import.
- Added separate MCD dry-validation and import controls to `prebill-admin.html`.
- Edge Function version 7 is active with JWT verification enabled.
- The importer enforces 58 documents and 1,917 associations. It never imports CPT descriptions, LCD narrative or clinical policy text.

**Current status:** Local archive inspection and source reconciliation are complete. The Edge Function and admin controls are deployed/committed, but the live admin page propagation and Edge Function dry-run have not yet been independently verified. No MCD rows have yet been imported, and the LCD release remains `received`.


### Final ingestion build status

- The uploaded archive SHA-256 matches the pinned checksum: `cbfd3be4479d30ebe92eccc1d0405ff5449e02e231a151e2599222aa05638587`.
- The MCD ingestion Edge Function is active at **version 8**, with JWT verification enabled.
- The date parser was hardened to validate CMS timestamp dates without silently accepting malformed values.
- The CMS MCD admin UI controls are committed to the repository. Static-page propagation is not yet independently verified.
- The remaining operational step is an authenticated administrator dry-run against the deployed Edge Function. It must return 58 active DME MAC LCD documents, 1,917 HCPCS Level II associations, 1,781 unique HCPCS codes and the pinned checksum before import is enabled.


## 12. MCD ingestion redesign after Edge memory failures

The CMS archive parsing workload has been moved out of the Supabase Edge Function. Versions 9 and 10 were confirmed in logs to exceed the worker memory cap (~317 MB peak); further server-side ZIP parsing retries are discontinued.

### Browser-side archive handling

- `prebill-admin.html` now accepts the original CMS `current_lcd.zip` file.
- The browser computes SHA-256 using Web Crypto and requires the pinned checksum `cbfd3be4479d30ebe92eccc1d0405ff5449e02e231a151e2599222aa05638587`.
- Browser-side fflate extracts the nested CSV archive one required CSV member at a time.
- Papa Parse reads only the allowlisted metadata columns. CPT descriptions and policy narrative are not sent to Supabase.
- The browser applies CMS contractor jurisdiction rules: multiple linked contractors use effective `CONTRACTOR_JURISDICTION` state assignments; single linked contractors use `LCD_X_PRIMARY_JURISDICTION`. State assignments are cross-checked against the staged CMS DME MAC state map.
- A strict count gate requires 58 active DME MAC LCD documents and 1,917 HCPCS Level II associations. Any mismatch blocks import.

### New compact upload endpoint

- Added `supabase/functions/ingest-cms-mcd-upload/index.ts`.
- Deployed as Supabase Edge Function version 2, active with JWT verification enabled.
- It accepts only compact parsed records, validates the administrator session, archive checksum, source counts, active LCD status and HCPCS Level II identifier format, then imports in small batches through service-role-only RPCs.
- It does not download or unzip the CMS archive, avoiding the previous Edge memory failure.
- Dry-run and import share the same validated browser parser; import remains staging-only and leaves the release `received`.

### Current status

The updated admin page and parser are committed to GitHub main. The new Edge Function is deployed. GitHub did not return an Actions run for the latest static-page commit, so live static-page propagation is not yet confirmed. No MCD records have been imported by the new pathway and no release has been approved.


## 13. CMS MCD LCD staging import — database verification passed

The administrator browser-side import completed. Direct Supabase database queries verified the staged rows.

- Release: `CMS-MCD-LCD-2026-12-27`
- Dataset: `mcd_lcd`
- Source: `cms_mcd_current_lcd`
- SHA-256: `cbfd3be4479d30ebe92eccc1d0405ff5449e02e231a151e2599222aa05638587`
- Release status: `received` (not approved)

### Verified database counts

| Check | Expected | Database |
|---|---:|---:|
| LCD document rows | 58 | 58 |
| HCPCS association rows | 1,917 | 1,917 |
| Unique HCPCS codes | 1,781 | 1,781 |
| Invalid HCPCS identifiers | 0 | 0 |
| Non-active/proposed LCD rows | 0 | 0 |
| Source checksum mismatches | 0 | 0 |
| Duplicate association groups | 0 | 0 |
| Missing association source metadata | 0 | 0 |

Every imported document is attached to the expected release. Every association joins to a staged LCD document. The release metadata records the archive checksum, source counts, CMS data-as-of date and that CPT descriptions were excluded.

**Disposition:** Database staging import and count/integrity verification passed. The release remains `received`. No promotion, public checker activation or production approval was performed. Remaining policy-semantic validation (jurisdiction-specific applicability, LCD revision/effective periods, article relationships and rule interpretation) is still required before any evaluator can rely on these references.


## 14. CMS MCD policy-reference semantic checks — staging only

Additional database checks were run after staging import:

- All 58 LCDs have an effective-date basis (original effective date or revision effective date).
- No inverted determination periods or revision periods.
- No revision end date without a revision start date.
- All 58 records carry the four DME MAC jurisdictions A/B/C/D, consistent with the CMS contractor links represented in this source snapshot.
- All 1,781 unique associated HCPCS codes are present in the staged January 2027 CMS HCPCS master.
- All association rows retain non-null HCPCS version, code group, source last-updated date/range fields.
- All 1,917 associations use source range flag `N`; no duplicate association groups.
- No missing source URLs or source checksum mismatches.

### Fail-closed evaluator verification

The MCD lookup function was invoked under a simulated service-role context for HCPCS E1390, Texas, DOS 2027-01-01. It correctly returned `not_evaluated` because the MCD release remains `received`. The state-to-DME-MAC mapping release also remains `received`, not `validated`.

Function privileges were checked: anon=false, authenticated=false, service_role=true.

### Important semantic boundary

The MCD export used here contains current/latest LCD versions and HCPCS associations, not the full historical LCD version archive or complete coverage criteria. The association table does not provide HCPCS code-effective/end dates; `last_updated` is retained as source metadata only and is not treated as a code-validity interval. A matching LCD/HCPCS association is only a document reference, never a coverage determination. Policy criteria, related articles, NCD interactions, historical version continuity, and any applicable jurisdiction-specific implementation still require separate source validation.

**Disposition:** Structural and association integrity checks passed. The release and state-map release both remain `received`; the evaluator remains fail-closed. No approval or production activation.


## 15. Additional CMS MCD relationship inventory

A second pass inspected the full nested CMS CSV archive (31 members) for supporting policy relationships associated with the 58 imported DME MAC LCD versions.

Source rows linked to the 58 LCDs:
- 135 related-article references, representing 78 distinct article IDs.
- 85 related-NCD references, representing 30 distinct NCD IDs.
- 57 LCD revision-history entries.
- 95 HCPCS code-group metadata rows.

These relationship tables are present in the official archive but were not part of the initial 58-document/1,917-code staging import. The current export does not include the full article document content. The HCPCS code-group paragraph field contains policy HTML and is intentionally not ingested as structured coverage logic.

**Next ingestion boundary:** Preserve article/NCD identifiers and versions, plus revision-history dates, as document relationship metadata only. Do not treat article linkage, NCD linkage, revision summaries or code-group paragraphs as coverage decisions. Retrieve and validate full related document content from the appropriate official CMS document exports before any policy criteria are represented in the checker.


## 16. CMS LCD relationship metadata staging extension

The import pipeline now stages relationship identifiers and revision dates separately from policy content:

- `private.dme_mcd_lcd_related_articles`: 135 references (78 distinct article IDs), retaining article ID/version, related order, contractor ID and source update date.
- `private.dme_mcd_lcd_related_ncds`: 85 references (30 distinct NCD IDs), retaining NCD ID/version and source update date.
- `private.dme_mcd_lcd_revision_history`: 57 revision dates and sequence numbers. CMS revision narrative HTML is deliberately excluded.

The new tables have RLS enabled, no anon/authenticated privileges, and service-role-only import RPCs. All three RPCs were exercised with synthetic rows inside a transaction and rolled back; no synthetic data remains.

The HCPCS association unique key was also corrected to the actual CMS source identity (LCD + HCPCS + HCPCS code version + code group), making repeat imports idempotent despite null code-effective-date fields. The migration applied successfully.

- Supabase MCD upload Edge Function version 3 is active with JWT verification.
- Browser parser now checks exact counts: 58 LCDs, 1,917 HCPCS associations, 135 article refs, 85 NCD refs and 57 revision dates.
- Browser parser inline JavaScript syntax checks passed.
- The updated GitHub Pages deployment is in progress. Relationship metadata has not yet been imported; current related metadata tables remain empty pending the next administrator import.
- LCD and state-map releases remain `received`; lookup remains fail-closed.


## 17. Post-import CMS MCD database reconciliation — 2027-01-01

The administrator's second import reported success. Direct database queries confirm the following persisted counts for release `CMS-MCD-LCD-2026-12-27`:

| Dataset | Expected | Database |
|---|---:|---:|
| Active DME MAC LCD documents | 58 | 58 |
| HCPCS Level II associations | 1,917 | 1,917 |
| Unique associated HCPCS codes | 1,781 | 1,781 |
| Related article references | 135 | 135 |
| Unique article IDs | 78 | 78 |
| Related NCD references | 85 | 85 |
| Unique NCD IDs | 30 | 30 |
| Revision-history dates | 57 | 57 |

Integrity checks:
- All 58 LCD IDs are unique; all are active, non-proposal documents.
- All document SHA-256 values match archive checksum `cbfd3be4479d30ebe92eccc1d0405ff5449e02e231a151e2599222aa05638587`.
- Zero invalid HCPCS identifiers, duplicate source identity keys, duplicate article/NCD/revision keys, or orphan relationship rows.
- Zero missing HCPCS source update dates.
- Zero invalid CMS source URLs across the four imported data groups.
- All 58 documents carry the four jurisdiction codes A/B/C/D.
- HCPCS source version/group/range metadata is populated for every association.
- Release metadata checksum matches the verified archive checksum.

Security and activation:
- LCD lookup function privileges: anon=false, authenticated=false, service_role=true.
- The LCD release remains `received`, not validated or approved. The DME MAC state mapping release also remains `received`.
- No production activation or coverage determination is enabled by this import.

**Result: database count reconciliation passed.** Structural integrity passed for the staged snapshot. This does not independently validate the substantive coverage criteria or establish coverage for any HCPCS code.


## 18. Further LCD policy-semantic review — 2027-01-01

A targeted review of the staged current-version snapshot found:

- All 58 LCD records are linked to four CMS DME MAC contractors (IDs 139, 140, 388, 389; contractor numbers 19003, 18003, 17013, 16013) and carry jurisdiction set A/B/C/D. This is consistent with the national DME MAC LCD set represented in the current CMS snapshot, but jurisdiction-specific application must still be confirmed against the actual policy and contractor/state mapping for the date of service.
- 135 related-article references point to six contractor IDs (137, 138, 139, 140, 388, 389). These are preserved as source relationships; they are not assumed to be DME MAC identifiers and are not used to infer policy applicability.
- One LCD (39591, External Upper Limb Tremor Stimulator Therapy, version 11) has no separate revision-history rows and no revision effective date in the current archive. Its original effective date is present (2024-04-07). This is recorded as a valid no-revision-history case, not silently filled with a synthetic revision.
- The current export represents the latest document versions only. The 57 revision-history date rows are not a substitute for prior full LCD versions or historical policy text.
- HCPCS associations are CMS document relationships, not code-validity intervals. The source `last_updated` date is retained as metadata and must not be used as a code effective date.
- Related article/NCD identifiers are references only. Article/NCD full text, policy criteria, NCD precedence, coding instructions, and LCD-specific coverage limitations must be separately retrieved and validated before any rule can be evaluated.

### Release disposition

No semantic basis currently exists to mark this release production-ready. Keep `CMS-MCD-LCD-2026-12-27` and the DME MAC state-map release in `received`. The evaluator must continue to return `not_evaluated` while either release is unapproved or while the requested HCPCS, jurisdiction, date basis, or relevant policy text is not fully resolved. No automatic positive coverage result may be derived from LCD membership alone.


## 19. CMS Article and NCD source-model foundations — 2027-01-01

Official CMS MCD Downloads documentation and the Article/NCD data dictionaries were reviewed.

Official snapshot available on the CMS Downloads page:
- Data as of 2026-12-27; released 2026-12-31.
- Current Article ZIP: `https://downloads.cms.gov/medicare-coverage-database/downloads/exports/current_article.zip`.
- Current NCD ZIP: `https://downloads.cms.gov/medicare-coverage-database/downloads/exports/ncd.zip`.
- CMS updates MCD datasets weekly on Thursdays.
- CMS states current LCD/Article exports contain only the latest document version; complete prior versions are not included. Current exports include revision history entries, but do not substitute for the full historical text archive.

### Article safeguards and schema
CMS Article dictionary confirms the base ARTICLE table contains a body/description field and associated coding crosswalks. CMS MCD downloads also require acceptance of AMA/ADA/NUBC licensing terms because local coverage datasets contain CPT/HCPCS coding information.

To avoid importing or redistributing third-party licensed coding content:
- Added `private.dme_mcd_article_documents` for metadata only.
- Explicitly excluded ARTICLE.description, CPT/ICD descriptions, and all article code/coding crosswalks from this initial commercial reference model.
- Draft articles are excluded by schema constraint (`display_id IS NULL`); only approved/retired status values are accepted.
- Article metadata does not itself constitute a coverage rule.

### NCD safeguards and schema
CMS NCD dictionary identifies NCD version, coverage level, manual section, effective/implementation/termination dates, coverage narrative fields, transmittal and change-request references, revision history, review status, and benefit-category crosswalks.

Added:
- `private.dme_mcd_ncd_documents`
- `private.dme_mcd_ncd_benefit_categories`
- Pre-registered staging release `CMS-MCD-NCD-2026-12-27`, status `received`.

NCD narrative fields are retained in a private staging model for later source-level review. They are not connected to an evaluator. Coverage level codes are constrained to CMS values 1/2/3. NCD and Article tables have RLS enabled and no anon/authenticated table privileges; service-role staging access only.

### Current state
- Article and NCD source ZIPs have not yet been ingested.
- Their staging tables are empty.
- No article/NCD release is approved.
- No Article or NCD content is used to produce a coverage result.
- Before ingestion, the original official CMS ZIPs must be supplied to the browser-side parser, checksummed, and reconciled against the CMS archive's own table counts and dictionaries. Article narrative and all third-party coding fields remain excluded from ingestion.


## 20. CMS MCD Article/NCD staging ingestion — 2027-01-01

### Implemented
- Added service-role-only batch RPCs for final Article metadata, NCD metadata, and NCD benefit-category crosswalk rows.
- Added service-role-only checksum registration RPC. Releases must already exist and remain in `received`; checksum conflicts are rejected.
- Deployed Edge Function `ingest-cms-mcd-policy-metadata`, ACTIVE version 2, JWT verification enabled, with administrator-role validation.
- Extended `prebill-admin.html` with separate Current Article ZIP and Current NCD ZIP browser-side validation/import controls.
- Browser processing extracts CMS nested CSV archives locally, calculates SHA-256, and sends only bounded batches (maximum 100 rows) to the protected Edge Function.
- Article ingestion explicitly excludes `ARTICLE.description` and coding crosswalks; draft articles are filtered out.
- NCD ingestion stages CMS metadata/narrative and benefit-category links in private tables. No NCD evaluator is connected.

### Security checks
- Article and NCD staging tables have RLS enabled and no anon/authenticated privileges.
- Article/NCD batch RPCs and checksum registration RPC are not executable by anon or authenticated; service_role execution is granted.
- Edge Function validates the administrator session and role before accepting records.
- No patient data is requested or processed.

### Not yet verified / operational gate
- Actual CMS Article and NCD ZIPs have not yet been uploaded through the admin page.
- Archive SHA-256 values, extracted table counts, and imported row counts are therefore not yet established.
- CMS CSV filenames/headers are checked at runtime; any mismatch stops validation before import.
- All releases remain `received`. Do not approve or activate until upload counts, checksum, duplicates, date semantics, and source reconciliation are independently reviewed.


## 21. MCD schema verification and ingestion hardening — 2027-01-01

The official CMS Article Data Dictionary (updated 2026-10-06) and NCD Data Dictionary (updated 2025-07-31) were checked against the browser-side parser and staging columns.

- Article base-table identifiers, version, type, title, publication/effective/end dates, status, last-updated date, article revision end date, retirement date, ICD-10 indicator, CMS coverage-policy reference and draft display ID are mapped from the documented CMS ARTICLE table.
- CMS explicitly identifies `description` as the Article body and lists coding crosswalk tables separately. Both remain excluded.
- NCD identifiers/version, national-coverage flag, coverage level, manual section/title, effective/implementation/termination dates, transmittal/change-request references, timestamps, lab indicator and AMA notice flag are mapped from CMS NCD_TRKG.
- NCD narrative fields and keyword/revision prose are now deliberately blanked by the browser parser pending licensing/content review. Benefit-category references are retained as their own CMS crosswalk.
- Browser validation now checks duplicate Article/NCD document keys, required dates and duplicate NCD benefit-category relationships before enabling import.
- CMS describes these downloads as latest/current versions only; a current snapshot must not be treated as a complete historical archive. Historical policy text needs a separate source/version retrieval strategy.

### Database gate checks
- Both Article and NCD release records are registered and remain `received`.
- Staging tables are empty before the administrator uploads source archives.
- Article batch RPC: anon=false, authenticated=false, service_role=true.
- Checksum registration RPC: anon=false.
- Edge Function `ingest-cms-mcd-policy-metadata` is active, version 2, JWT verification enabled.
- No source archive has yet been imported; no release checksum is registered.
