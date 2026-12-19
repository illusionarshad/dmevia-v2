-- Certificate issuance is handled server-side by the enrollment-completion trigger.
-- Learners read their own issued certificate through the table's ownership RLS policy.
drop function if exists public.learning_issue_course_certificate(uuid);
