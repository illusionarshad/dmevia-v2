# DMEvia Compliance Suite — Feature Backlog

Status: Updated 2027-01-01 (CMS archive import verified).

## Active feature work

1. **Pre-Bill HCPCS Quick-Check + DME Billing Workflow Intelligence**
   - [Foundation complete] Private, RLS-protected, versioned CMS source/release, HCPCS-code and requirement tables are in place; five official CMS source records are registered.
   - [Staged, not production-approved] 82 CMS prior-authorization HCPCS rows and 105 CMS F2F/WOPD HCPCS rows are loaded with source/version metadata. All remain `requirement_status='unknown'`. All 82 PA rows now have normalized CMS Operational Guide phase/date/state arrays; 19 codes have multi-phase or state-dependent implementation. F2F/WOPD effective dates have now been reconciled for all 105 current entries against 87 FR 2051, 88 FR 2546, 89 FR 41324, 91 FR 1250 and 91 FR 47972. The 46 statutory PMD entries are separately flagged. A temporal-period table preserves 106 periods, including L1833's 2022 initial period, 2024 removal and 2026 re-addition. Historical pre-2022 PMD checks fail closed to `not_evaluated` rather than incorrectly reporting no requirement. All 105 requirement statuses remain `unknown`.
   - [Backend safeguards complete; public evaluation still disabled] The original HCPCS evaluator remains service-role-only and fails closed until a validated HCPCS release exists. Added service-role-only PA phase evaluator and F2F/WOPD list-membership evaluator. Both fail closed until their source release and row are explicitly approved. The PA evaluator now requires an explicit date basis: `date_of_service` for purchase claims and `initial_delivery_date` for rental series. Transactional tests passed for PA state/date phases, nationwide transitions, ST exception candidate handling, non-FFS program handling, F2F historical gaps/reinstatement, and statutory PMD safeguards. ST modifier now triggers manual exception review and retains the 50% prepayment-review flag; it does not automatically clear PA. Anon/authenticated execution remains revoked. No public endpoint is enabled.
   - [Archive validation and bulk import complete; releases not approved] Official CMS January 2027 archives passed ZIP integrity checks and were imported into private staging tables. HCPCS: 8,929 procedure rows / 8,929 unique codes. DMEPOS: 3,538 fee combinations / 2,127 distinct codes / 187,514 state-rate entries (53 per combination). HCPCS archive: fixed-width CMS record layout parsed using code columns 1–5 and record type column 11. It contains 8,929 unique Level II procedure records (RIC 3), 7,732 description continuation records (RIC 4), 389 modifier records (RIC 7) and 207 modifier continuation records (RIC 8). Procedure prefixes A-C and E-V are represented; no D-series records were found. Action-code counts and code activation/termination date availability are recorded in release metadata. Fee archive: 3,538 main DMEPOS fee rows, 2,127 distinct HCPCS codes, 114 columns, 108 state/territory non-rental/rental rate columns and 50 PEN fee rows identified separately.
   - [Fee data QA] All fee values parsed as numeric where populated; no negative prices, invalid HCPCS code formats, duplicate composite fee rows or missing-all-state-rate rows were detected. Workbook contains 3,538 code/modifier/jurisdiction/category combinations across 2,127 codes; the ASCII source contains 187,514 state-specific records (53 state/territory records per combination). Jurisdiction/category dimensions are preserved in the private staging schema.
   - [Release metadata and import verified] Both exact SHA-256 checksums, official source URLs, row counts and import state are recorded in CMS release metadata (`row_data_loaded=true`). Database QA confirms no duplicate fee combinations, invalid HCPCS formats, missing state-rate maps, missing fee descriptions, or unexpected jurisdiction/category values. Both releases deliberately remain `received`; no public evaluation is enabled.
   - [Fee data schema complete] Added private RLS-protected `dme_dmepos_fee_schedule` table, preserving jurisdiction, category, modifiers, ceiling/floor, original base-year and updated fee amounts, status/region flags, and state-level rural/non-rural pricing.
   - [Importer deployed] Added administrator-only Edge Function `ingest-cms-prebill-reference`. It downloads only the two allowlisted official CMS ZIP URLs, verifies exact SHA-256 checksums, validates expected record counts/layouts, groups all 53 state/territory fee records per fee combination, and supports dry-run before write.
   - [Admin operations UI added] Added noindex `prebill-admin.html` page. It verifies the signed-in user's `dmevia_admins.role='admin'`, runs dry validation first, and requires a separate confirmation before bulk import. It is not linked from public navigation.
   - [Bulk import RPC QA] Service-role-only HCPCS and fee batch RPCs were added. Transactional smoke tests inserted one synthetic HCPCS row and one synthetic fee row and rolled them back successfully. Confirmed anon/authenticated cannot execute the RPCs or read the private tables; service_role can execute the RPCs.
   - [Import complete] Administrator-triggered import completed. Supabase verification: 8,929 HCPCS rows; 3,538 fee combinations; 187,514 state-rate entries; all 3,538 fee combinations contain exactly 53 state entries. Release validation remains pending.
   - [Safety] CMS Level II procedure records and modifier records are parsed separately; numeric CPT data is not loaded as Level II HCPCS, and no ADA D-series records were found. Fee schedule amounts are not treated as coverage rules.
   - [PA source reconciliation complete; evaluation still gated] All 82 PA entries have normalized phase/date/state arrays from the CMS DMEPOS PA Operational Guide updated 2026-09-02. Nineteen codes have multi-phase/state-dependent logic. L1833 uses 2026-10-28 per the Federal Register/list table; the CMS guide footnote separately references 2026-10-26 reinstatement, so that discrepancy is documented and the Federal Register date controls pending CMS clarification. Program exclusions (MA, VA, IHS, Part A/B demonstrations), ST/competitive-bidding exceptions, and rental-series initial-delivery-date logic require additional claim context and are not yet implemented.
- Next: design a single context-rich orchestration function that accepts payer/program, claim type, HCPCS, state, modifiers, date of service, initial delivery date (rental series), written-order date and encounter date; orchestrate the internal membership evaluators without claiming documentation completeness. Complete remaining source validation for HCPCS and fee fields; build fee lookup tests preserving category, jurisdiction, modifiers and state-rate context. Keep all CMS releases `received` until source-level validation and deterministic test cases pass.
   - Validate HCPCS code status and effective dates against the applicable CMS quarterly file.
   - Show applicable Medicare DMEPOS fee-schedule context, required prior authorization, face-to-face encounter and WOPD flags, and relevant DME MAC LCD/article references where verified.
   - Apply payer, jurisdiction, date-of-service and product-category context; never treat a code lookup alone as a coverage determination.
   - Cite authoritative sources on every rule, record source version/effective date/retrieval date, and flag stale or conflicting information.
   - Add independent workflow guidance for users of Brightree, NikoHealth, DMEWorks!, Bonafide/WellSky, CPR+ and other common DME/HME billing systems.
   - Explain how to locate, review, and map relevant fields/work queues in each platform using only publicly documented workflows and user-provided context.
   - Do not claim affiliation, endorsement, certification, partnership, API integration or live access to any third-party platform.
   - Do not scrape, automate, access or modify third-party accounts. Any future API/import integration requires documented authorization, approved API terms, security review and user consent.
   - Support safe, user-controlled workflows: generic field mapping and optional de-identified CSV templates; no patient data/PHI in the initial release.
   - Produce explainable pass / warning / action-required findings, with rule-level evidence and a human review checkpoint; never guarantee payment or claim acceptance.
   - Preserve existing Basic, Professional and Enterprise plans, Paddle checkout, Supabase authentication and the current DMEvia warm visual theme.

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
