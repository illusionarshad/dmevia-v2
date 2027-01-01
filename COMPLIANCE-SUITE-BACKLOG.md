# DMEvia Compliance Suite — Feature Backlog

Status: Updated 2027-01-01.

## Active feature work

1. **Pre-Bill HCPCS Quick-Check + DME Billing Workflow Intelligence**
   - [Foundation complete] Private, RLS-protected, versioned CMS source/release, HCPCS-code and requirement tables are in place; five official CMS source records are registered.
   - [Staged, not production-approved] 82 CMS prior-authorization HCPCS rows and 105 CMS F2F/WOPD HCPCS rows are loaded with source/version metadata. Both releases remain in `received` status until row-level dates, scope and phase logic are independently validated.
   - [Backend safeguard complete] Added a service-role-only evaluation RPC that fails closed to `not_evaluated` until a validated HCPCS release exists; invalid inputs are rejected. No public endpoint is enabled.
   - Next: ingest and validate the January 2027 HCPCS ZIP and DMEPOS fee schedule, then reconcile each PA/F2F effective date and jurisdiction before approving any dataset.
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
