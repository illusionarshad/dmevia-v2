# CMS Article Applicability Analysis

**Snapshot:** `CMS-MCD-ARTICLE-2026-12-27`  
**Source data as of:** 2026-12-27; released 2026-12-31  
**Analysis run:** 2027-01-02  
**Scope:** Read-only analysis of the imported CMS Current Article snapshot and its relationship to the validated DME MAC LCD snapshot. No production data or compliance logic was changed.

## Executive conclusion

The metadata refresh is correct, but the Current Article snapshot is not sufficient to determine historical or claim-date applicability. Keep Article data informational and keep the release in `received` status. Do not use Article status `A`, publication date, or a current-version match as a standalone applicability decision.

CMS confirms that:
- `article_eff_date` is the date an Article becomes effective, or the date by which the contractor expects providers to comply with its coverage/coding rules. It is nullable.
- `last_updated` is the date the version was created.
- `article_end_date` and `article_rev_end_date` have distinct meanings; both are optional.
- Article status `A` means the version is approved, not necessarily that it is effective on a given date.
- The Current Article download contains only the latest version of each Article; historical versions must be obtained through the MCD Archive / version-specific MCD access.

Official references:
- CMS Article Data Dictionary (updated 2026-10-06): https://www.cms.gov/medicare-coverage-database/downloads/article%20data%20dictionary.pdf
- CMS Article report field definitions: https://www.cms.gov/medicare-coverage-database/reports/local-coverage-articles-alphabetical-report.aspx
- CMS MCD Downloads and version scope: https://www.cms.gov/medicare-coverage-database/downloads/downloads.aspx
- CMS MCD help on Article/LCD relationships and document types: https://www.cms.gov/medicare-coverage-database/help/all-page-help-text.aspx

## Production snapshot checks

All figures below were independently queried from production by joining the six Article tables to the pinned release ID.

| Measure | Verified value |
|---|---:|
| Article metadata records | 1,972 |
| Article type lookup rows | 6 |
| Article-HCPCS associations | 17,392 |
| Article-HCPCS-group associations | 1,701 |
| Article-contractor associations | 26,763 |
| Article-primary-jurisdiction associations | 258 |
| Checksum equals pinned archive SHA-256 | Yes |
| Release validation status | `received` |

Metadata field populations:

| Field | Populated |
|---|---:|
| Publication date | 1,972 |
| Effective date | 1,091 |
| Article end date | 0 |
| Last updated date | 1,972 |
| Revision end date | 1 |
| Date retired | 0 |
| CMS coverage policy reference | 796 |

The metadata-only refresh did not rewrite any association rows. All four association counts are unchanged from the pre-refresh integrity audit.

## Effective-date analysis

The 1,972 records divide by CMS Article type as follows:

| Article type | Total | Effective date present | Effective date absent |
|---|---:|---:|---:|
| Article (type 1) | 119 | 116 | 3 |
| SAD Exclusion Article (type 3) | 8 | 8 | 0 |
| Response to Comments (type 5) | 833 | 0 | 833 |
| Billing and Coding (type 6) | 1,012 | 967 | 45 |
| **Total** | **1,972** | **1,091** | **881** |

Interpretation:
- All 833 Response to Comments records have no effective date. These are a distinct Article type and must not be treated as operative billing/coding instructions solely because they have status `A`.
- Three type-1 Articles and 45 Billing and Coding Articles also have no effective date. Their applicability is unknown from this snapshot and must remain fail-closed / manual review if ever surfaced in a user workflow.
- Six SAD Exclusion Articles have future effective dates of 2027-01-16. They must not be represented as currently effective before that date.
- Ten records have a publication date later than the analysis date (2027-01-24). Their publication date is not a substitute for an effective date; all ten have no effective date in this snapshot.
- CMS defines the effective date separately from publication and last-updated dates. Do not derive effective date from either of those fields.
- Zero Article end dates and zero retirement dates are consistent with nullable fields in a Current snapshot and are not, by themselves, evidence of a failed import. The one populated revision-end date is retained as source data.

A focused crosswalk against the existing DME HCPCS reference list found only one missing-effective-date Article-HCPCS association intersecting that list: Article 58641, Billing and Coding for IDTFs / low-dose CT screening, code G0296. This is a counseling service, not DME equipment. This check does not establish any missing-effective-date DME equipment Article. Do not infer DME relevance from a broad HCPCS reference-list match alone.

## DME MAC LCD related-Article version reconciliation

The validated LCD snapshot contains 135 related-Article references.

| Check | Count |
|---|---:|
| Total LCD-to-Article references | 135 |
| Exact Article ID + version match in Current Article snapshot | 27 |
| Reference points to an older Article version | 108 |
| Article ID absent from Current Article snapshot | 0 |
| Reference version newer than Current Article snapshot | 0 |
| Exact-version references with matching contractor association | 27 |

All 108 non-exact references are version-history gaps, not missing Article IDs. The Current Article download contains only the latest version; it does not include historical versions. The exact-version references all have a corresponding Article-contractor row for the LCD reference contractor. Preserve the original Article version recorded by each LCD. Never silently replace an older version pointer with the latest Article version.

The largest observed version gap is 120 versions. This reinforces that a simple “use current version” substitution would be unsafe.

## Safe applicability model (not yet implemented)

If an informational Article cross-reference is added later, it should expose source facts and uncertainty, not adjudicate coverage:

1. **Identity:** exact Article ID and version, source release, source checksum, Article type label.
2. **Approval state:** preserve CMS `A` / `R` as the source approval/retirement status. Do not label `A` as “effective”.
3. **Date facts:** publication date, effective date, last-updated date, end date, revision-end date and retirement date as separate nullable fields.
4. **Temporal result:** only describe “future effective” when a source effective date is later than the requested date; only describe “effective-date reached” when a source effective date exists and is on/before the requested date. Missing effective date must return “unknown / manual review”, never infer from publication date.
5. **Version binding:** require exact Article ID/version match for LCD-related Article references. A newer version is not an automatic replacement for a historical version.
6. **Contractor and jurisdiction:** require the exact contractor association and validate the service jurisdiction separately. Do not infer nationwide applicability from an Article ID or HCPCS association.
7. **Scope:** Article data remains an informational supporting source only. No coverage, medical necessity, claim acceptance, reimbursement or payment determination.

## Historical-version retrieval and licensing gate

The CMS Coverage API supports version-specific Article retrieval: `GET /v1/data/article/` accepts an Article ID and an optional version; omitting the version returns the most recent version. However, CMS marks the Article endpoint as requiring a license-agreement token. The API documentation says this token is obtained by calling `/v1/metadata/license-agreement`, is valid for one hour, and represents acceptance of the AMA, ADA and AHA license terms.

Official API references:
- API overview: https://api.coverage.cms.gov/
- OpenAPI documentation: https://api.coverage.cms.gov/docs/swagger/index.html
- API release notes: https://api.coverage.cms.gov/docs/release_notes

**Licensing incident and current gate (updated 2027-01-02):** The CMS license-agreement endpoint was accessed during the authorization workflow. Its HTTP 200 response explicitly stated that visiting the endpoint constituted acceptance and returned a temporary token. The token was not used, copied into project files, or used to call any Article endpoint; no historical Article retrieval was performed. Because the endpoint stated that acceptance occurred, project records must not claim that no agreement was accepted. This record is factual, not a legal conclusion about enforceability, the identity of the contracting party, or the scope of obligations. Do not request another token, call licensed Article endpoints, retrieve historical versions, redistribute potentially licensed content, or enable Article-derived customer-facing/AI features until qualified counsel has reviewed the complete terms and the acceptance event, and the relevant rights holders/CMS have clarified the planned commercial use in writing or the required licences have been obtained. Preserve the existing data and audit trail pending that review. Continue only independent development and data work demonstrably outside the restricted content.

## Current disposition — legal hold enforced (updated 2027-01-02)

- Article release remains `received`; its separate `automation_approval_status` is `blocked`. Do not approve it.
- Article/NCD tables remain private and isolated from the Pre-Bill orchestrator.
- CMS MCD Article archive, Article/NCD metadata and mixed LCD/Article/NCD ingestion Edge Functions are disabled with HTTP 410 responses. The corresponding Article/NCD and related-Article/NCD/revision-history import RPCs no longer grant execute permission to `service_role`; only the database owner retains execute permission.
- The Pre-Bill administrator UI disables MCD archive and Article/NCD upload, validation and import controls. Existing staged records were preserved and not deleted.
- The remaining current LCD/HCPCS reference import path is separately gated; its release defaults to `automation_approval_status='blocked'` and cannot be used by Pre-Bill until explicit approval is recorded.
- Do not retrieve historical Article versions, call licensed Article endpoints, or enable Article-derived customer-facing/AI features until qualified counsel reviews the complete terms and acceptance event, and CMS/relevant rights holders clarify DMEvia's commercial use in writing or the required licences are obtained.
- Any future technical work must be separately authorized after that review. Preserve the current snapshots and audit trail; do not infer that public download availability grants commercial reuse rights.
