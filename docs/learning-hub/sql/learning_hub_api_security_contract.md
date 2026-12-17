# Learning Hub API and Security Contract
**Target:** DMEvia production Supabase, PostgreSQL 17  
**Status:** Foundation schema and draft Course 3 records deployed to production on 2026-12-18. Edge Functions and entitlement enforcement remain pending.

## Core access rules
- Authentication is required for learner catalog access.
- Published content visibility is separate from entitlement: backend must verify the user's active plan/entitlement before course enrollment or lesson delivery if the product is paid.
- DMEvia content managers must be present in `public.dmevia_admins`.
- Client-supplied scores, pass/fail flags, completion timestamps, enrollment status, and user IDs are never trusted.
- Correct answers and rationales remain in `private.learning_question_keys`, outside exposed schemas and unavailable to browser/mobile roles.
- Use a Supabase secret key only in trusted server/Edge Function environment variables. Never ship it in Android/iOS/browser app configuration.

## Edge Function contracts

### 1. `learning-enroll`
**Input:** `course_id`  
**Authentication:** required  
**Server checks:** authenticated user ID from verified JWT; course is published; user has active DMEvia entitlement; enrollment is not suspended/cancelled.  
**Writes:** upsert `learning_enrollments` for authenticated user.  
**Returns:** enrollment ID, course ID, enrollment status.  
**Must not accept:** `user_id`, arbitrary plan name, entitlement override.

### 2. `learning-start-attempt`
**Input:** `assessment_id`  
**Authentication:** required  
**Server checks:** published course/lesson/assessment; active enrollment and entitlement; max attempts; no existing in-progress attempt if policy forbids parallel attempts.  
**Writes:** create next `learning_assessment_attempts` row with server-calculated attempt number.  
**Returns:** attempt ID and published question text/options only. Never return answer keys or private rationale.

### 3. `learning-submit-attempt`
**Input:** `attempt_id`, response list of `question_id` and selected option keys.  
**Authentication:** required  
**Server checks:** attempt belongs to authenticated user, is in progress, assessment remains valid, question IDs belong to that assessment, selected keys exist in the visible options, no duplicate question responses, required questions answered.  
**Scoring:** read correct keys from `private.learning_question_keys` using server secret; calculate score from question points; compare to assessment passing score; write score, passed, submitted/scored timestamps and scoring version.  
**Writes:** responses, attempt outcome, progress.  
**Returns:** score, pass/fail, allowed post-submit explanations. Never accept score/pass from client.

### 4. `learning-update-progress`
**Input:** `lesson_id`, `percent_complete` or trusted completion event.  
**Authentication:** required  
**Server checks:** user has active enrollment; lesson belongs to enrolled course; lesson is published; progress monotonicity policy; completion requirements.  
**Writes:** upsert `learning_progress`. Completion should be granted by server rule (e.g. lesson viewed threshold plus required assessment passed), not an arbitrary client boolean.

## Existing subscription integration
Production already has a `public.subscriptions` table with `user_id`, `subscription_status`, `plan_name`, `current_period_end`, and `paddle_environment`. Before implementing entitlement checks, inspect real status values and current Rule Radar / product entitlement logic. Reuse the established entitlement service; do not invent a parallel subscription interpretation or assume a non-expired date alone means active.


### Observed subscription data (read-only inspection, 2026-12-18)
The production `subscriptions` table currently contains three rows, all showing `plan_name='Basic'`, `subscription_status='active'`, and `paddle_environment='sandbox'`. This is not enough evidence to authorize paid Learning Hub access in live production. The entitlement function must explicitly distinguish sandbox from live subscriptions and follow the existing Paddle entitlement logic. Do not treat these sandbox rows as live paid entitlements.

## RLS test matrix
| Actor | Published catalog | Draft catalog | Own enrollment/progress/attempt | Other user's learning records | Answer keys |
|---|---|---|---|---|---|
| anon | Denied | Denied | Denied | Denied | Denied |
| authenticated learner | Read (if API exposed; entitlement separately enforced by server) | Denied | Read only | Denied | Denied |
| authenticated non-admin write | Denied | Denied | No direct writes | Denied | Denied |
| DMEvia admin | Read/manage catalog | Read/manage | Own rows only unless separately authorized | Denied by default | Denied from client |
| Edge Function service role | Server-mediated | Server-mediated | Trusted server writes | Trusted server writes | Read/write |

## Acceptance tests before production
1. All 10 tables exist and all public tables have RLS enabled.
2. No anon grants exist on Learning Hub tables.
3. Authenticated role has only intended read/catalog write grants; policies prevent non-admin writes and cross-user reads.
4. `private.learning_question_keys` is not in exposed schemas and has no anon/authenticated schema/table privileges.
5. Published catalog read works only for authenticated clients and published records.
6. Draft records are invisible to non-admins.
7. Attempt start enforces enrollment, active entitlement, max attempts and question publication.
8. Submission rejects another user's attempt, wrong assessment question, unknown option key, duplicate response, and second submission.
9. Server calculates score; client cannot set score/pass/completed fields.
10. Lesson completion cannot be marked without configured completion criteria.
11. Verify API exposure allow-list in Dashboard > Integrations > Data API; SQL grants and RLS are not a substitute for exposure configuration.
12. Run security/performance advisors after schema is applied to a test project.

## Known existing-project advisor baseline (2026-12-18)
Supabase security advisor currently reports:
- 16 RLS-enabled tables with no policies, including several private-schema tables and `public.paddle_checkout_attempts`, `public.paddle_webhook_events`, and `public.rule_radar_automation_log`.
- Leaked-password protection disabled.
Performance advisor reports two unindexed foreign keys in private regulatory-analysis tables and multiple unused indexes. These are pre-existing findings and were not caused by the Learning Hub design. Review separately; do not change unrelated tables during this workstream.

## Supabase platform notes
- Supabase CLI v3 is current; database commands target local by default. Hosted changes require explicit remote targeting and confirmation.
- Supabase is deprecating legacy `anon`/`service_role` keys in early 2027. Prefer publishable key for clients and secret key for server-side use.
- New public tables may not be automatically exposed through Data API. Confirm project API settings and explicit grants.
