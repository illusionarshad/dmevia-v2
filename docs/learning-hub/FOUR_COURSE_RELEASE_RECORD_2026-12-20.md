# DMEvia Learning Hub — Four-Course Release Record
**Release date:** 2026-12-20  
**Production database:** `dmevia-production` (`bqdixzojehjsrjjasudd`)  
**Repository:** `illusionarshad/dmevia-v2`  
**Scope:** Four published courses; 24 lessons; 24 assessments; 120 questions; 120 private answer keys.

## Published curriculum
| Code | Course | Lessons | Assessments | Questions | Sources |
|---|---|---:|---:|---:|---:|
| C1 | DMEPOS Foundations | 6 | 6 | 30 | 12 |
| C2 | Medicare Coverage and Documentation | 6 | 6 | 30 | 13 |
| C3 | Billing, Claims and Reimbursement | 6 | 6 | 30 | 34 |
| C4 | Compliance, FWA and Equipment Operations | 6 | 6 | 30 | 23 |

Course 1's original manuscript was not recoverable from the available repository/database history, so it was reconstructed as **DMEPOS Foundations**. Course 2's previously established title, **Medicare Coverage and Documentation**, was retained. Both courses are now published.

## Quality controls
- Deterministic course QA: C1 passed (0 blockers, 0 warnings, 2 informational source-access notices); C2 passed (0 findings); C3 passed (0 blockers, 0 warnings, 3 informational notices); C4 passed (0 blockers, 0 warnings, 6 informational notices).
- ChatGPT-assisted semantic QA: all four courses completed with 0 findings, 0 blockers and 0 warnings. Human confirmation was marked not required, consistent with the project's approved automated workflow.
- Cross-course question integrity: 120 questions; every question has four distinct options, one valid correct key, and a rationale. No missing or mismatched answer keys were found.
- All lessons have registered HTTPS sources. Two C1 sources returned HTTP 403 to automated access; they are official SSA/HHS sources and are recorded as access-restricted informational notices, not invalid sources.
- Two C3 sources are intentionally future-effective (CMS LCD L33789 v49 effective 2026-12-20; CY 2027 DMEPOS fee schedule effective 2027-01-01). The source-currentness scheduler retains them as not current until their effective dates.
- No manual lesson-by-lesson verification workflow is required. AI review is not legal certification or a substitute for professional judgment on an individual claim.

## Learner-record protection
C1 and C2 were added as new course records. Existing C3/C4 lesson content, learner progress, attempts, enrollments and certificates were not altered. Final database check shows one existing enrollment and one certificate each for C3 and C4; no enrollments/certificates were created for C1/C2.

## Source and migration artifacts
- Course 1 and Course 2 curriculum manuscripts: `docs/learning-hub/course-1/` and `docs/learning-hub/course-2/`.
- Idempotent draft seed: `supabase/migrations/20261219215800_restore_courses_1_2_draft_curriculum.sql`.
- Guarded publication migration: `supabase/migrations/20261220110000_publish_courses_1_2_after_automated_qa.sql`.

## Remaining operational checks
- Confirm the next scheduled source-currentness run after U.S. date rollover promotes CMS LCD L33789 v49 on its effective date.
- Validate the authenticated learner journey in the production browser with a standard learner account; the public Learning Hub page redirects unauthenticated visitors to the account sign-in page by design.
- Preserve existing C3/C4 published content until any proposed corrections can be applied without invalidating learner progress or assessment history.
