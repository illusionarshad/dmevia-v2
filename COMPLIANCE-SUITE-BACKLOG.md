# DMEvia Compliance Suite — Deferred Feature Backlog

Status: Deferred by user request on 2027-01-01. Do not begin implementation until the user explicitly asks.

## Deferred features

1. **Pre-Bill HCPCS Quick-Check**
   - Search by HCPCS code.
   - Show verified Medicare prior authorization, face-to-face, WOPD and applicable LCD/LCA references.
   - Source every result to current CMS/DME MAC material and display a verification date.
   - Consider a limited free daily allowance and subscriber entitlements only after validating plan access controls.

2. **Staff Training Log & Completion Certificates**
   - Record staff training completion against Learning Hub courses.
   - Generate dated completion certificates and an auditable training log.
   - Requires account-level persistence, user identity, permissions and certificate verification.

3. **Claimed & Verified Directory Listing**
   - Connect paid supplier plans with a claimed supplier profile and clearly scoped verification badge.
   - Integrate with the existing supplier directory and CMS/supplier-submitted data provenance.
   - Define exactly what is checked; never imply blanket accreditation, CMS endorsement or general compliance certification.

## Active work delivered in the initial release

- Effective-Date Calendar
- Printable Compliance Action Kits
- TPE & Denial-Prevention Readiness Tracker

Preserve existing Basic, Professional and Enterprise plans, Paddle checkout, Supabase authentication, supplier directory behavior, shared header/footer and the current DMEvia warm visual theme when implementing deferred features.
