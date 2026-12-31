# DMEvia Compliance Suite — Feature Backlog

Status: Updated 2027-01-01.

## Active feature work

1. **Claimed & Verified Directory Listing**
   - Allow an authorised supplier representative to claim an existing CMS directory location without creating a duplicate supplier profile.
   - Verify the claimant's authority through a documented review process; business email access alone is not sufficient.
   - Keep supplier-account approval, listing ownership/claim approval, NPI verification and any public verification badge as separate states.
   - Display a narrowly scoped badge only after the required checks have been completed and recorded.
   - Integrate with the existing supplier account, membership, location and administrator review workflow.
   - Preserve CMS source data and supplier-submitted data provenance.
   - Connect paid supplier-plan entitlements only after validating the existing Basic, Professional and Enterprise subscription model and Paddle state.

## Deferred features

1. **Pre-Bill HCPCS Quick-Check**
   - Search by HCPCS code.
   - Show verified Medicare prior authorization, face-to-face, WOPD and applicable LCD/LCA references.
   - Source every result to current CMS/DME MAC material and display a verification date.
   - Consider plan entitlements only after validating plan access controls.

2. **Staff Training Log & Completion Certificates**
   - Record staff training completion against Learning Hub courses.
   - Generate dated completion certificates and an auditable training log.
   - Requires account-level persistence, user identity, permissions and certificate verification.

## Previously delivered features

- Effective-Date Calendar
- Printable Compliance Action Kits
- TPE & Denial-Prevention Readiness Tracker

Preserve existing Basic, Professional and Enterprise plans, Paddle checkout, Supabase authentication, supplier directory behavior, shared header/footer and the current DMEvia warm visual theme when implementing features.
