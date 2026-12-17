# Learning Hub SQL Design — Course, Content, Assessment and Progress
**Target:** Supabase project `dmevia-production` (`bqdixzojehjsrjjasudd`)  
**Database:** PostgreSQL 17  
**Review date:** 2026-12-18  
**Status:** Design prepared; NOT applied to production.

## Existing schema compatibility
The production public schema currently includes profiles, subscriptions, Rule Radar, admin registry, Paddle webhook/checkout, and supplier account/location tables. No Learning Hub tables currently exist. The design does not alter existing tables and uses the existing `public.dmevia_admins` registry for content-management authorization.

## Proposed tables
1. `learning_courses` — course metadata, lifecycle, version and jurisdiction.
2. `learning_lessons` — ordered lesson manuscripts, regulatory status and human approval gate.
3. `learning_lesson_sources` — source URLs, source type, jurisdiction, effective date and last-checked date.
4. `learning_assessments` — one assessment per lesson, pass score and attempt policy.
5. `learning_questions` — question text and visible options only.
6. `private.learning_question_keys` — correct option keys and rationales, inaccessible to browser roles.
7. `learning_enrollments` — learner/course enrollment state.
8. `learning_assessment_attempts` — attempt lifecycle and server-calculated score.
9. `learning_assessment_responses` — learner-selected options.
10. `learning_progress` — per-user lesson completion.

## Security decisions
- RLS is enabled on every public table.
- Authenticated users can read published course content only.
- Draft/unpublished content is limited to DMEvia admins in the existing admin registry.
- Learners can read only their own enrollment, attempt, response and progress rows.
- Learner mutations are server-mediated through trusted Edge Functions; no client-side score or completion writes.
- Answer keys are in the non-exposed `private` schema; no grants to anon/authenticated.
- Minimal authenticated grants are explicit because Supabase changed default Data API exposure behavior in 2026. RLS remains independently required. In addition, confirm the Learning Hub tables are included in the project's Data API exposed-table/allow-list settings; SQL grants and RLS do not by themselves add a table to an API allow list.
- Use the new Supabase publishable key in clients and secret key only on trusted servers/Edge Functions. Supabase has announced deprecation of legacy `anon` and `service_role` keys in early 2027; migrate clients/backends before the announced cutoff. Never place a secret/service-role key in mobile or browser builds.
- Subscription/product entitlement checks should be enforced server-side before enrollment/content delivery; do not assume authentication equals paid access.

## Regulatory publication gate
A lesson cannot transition to `published` unless `regulatory_review_status='approved'` and `human_approved_at` is populated. Dynamic CMS sources must be refreshed before publication and on their review due date.

## SQL and implementation artifacts
- `learning_hub_schema_proposal.sql` — normalized schema, RLS policies, minimal grants and private answer-key store.
- `course_3_seed_draft.sql` — six revised Course 3 manuscripts, six draft assessments, 30 draft questions, private answer keys, and source references. All records are seeded as draft/pending human review.
- `learning_hub_api_security_contract.md` — Edge Function contracts, entitlement integration rules and RLS acceptance matrix.
- `post_migration_verification.sql` — read-only checks for table counts, RLS, grants, draft content and answer-key isolation.

These are design artifacts, not production migrations. Review and test in a non-production branch/local database before production. No production DDL or seed inserts have been run. The SQL proposal was not executed against production. Supabase CLI v3 now targets local by default and requires explicit `--remote` plus confirmation for hosted changes; use the current CLI migration workflow when the project owner authorizes implementation.
