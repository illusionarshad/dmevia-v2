-- Add covering indexes for foreign keys identified by the Supabase database linter.
-- These indexes improve parent-row update/delete checks and common joins without changing data.
create index if not exists learning_content_revisions_course_id_idx on private.learning_content_revisions(course_id);
create index if not exists learning_content_revisions_proposed_by_idx on private.learning_content_revisions(proposed_by);
create index if not exists learning_content_revisions_reviewed_by_idx on private.learning_content_revisions(reviewed_by);
create index if not exists learning_course_approvals_reviewer_id_idx on private.learning_course_approvals(reviewer_id);
create index if not exists learning_course_approvals_supersedes_approval_id_idx on private.learning_course_approvals(supersedes_approval_id);
create index if not exists learning_qa_findings_lesson_id_idx on private.learning_qa_findings(lesson_id);
create index if not exists learning_qa_runs_initiated_by_idx on private.learning_qa_runs(initiated_by);
create index if not exists learning_semantic_qa_findings_course_id_idx on private.learning_semantic_qa_findings(course_id);
create index if not exists learning_semantic_qa_findings_lesson_id_idx on private.learning_semantic_qa_findings(lesson_id);
create index if not exists learning_semantic_qa_findings_run_id_idx on private.learning_semantic_qa_findings(run_id);
create index if not exists learning_semantic_qa_runs_course_id_idx on private.learning_semantic_qa_runs(course_id);
create index if not exists learning_semantic_qa_runs_initiated_by_idx on private.learning_semantic_qa_runs(initiated_by);
create index if not exists learning_source_verification_log_lesson_id_idx on private.learning_source_verification_log(lesson_id);
create index if not exists regulatory_analysis_units_discovery_chunk_idx on private.regulatory_analysis_units(discovery_id, source_chunk_index);
create index if not exists regulatory_documents_source_key_idx on private.regulatory_documents(source_key);
create index if not exists learning_assessment_attempts_assessment_id_idx on public.learning_assessment_attempts(assessment_id);
create index if not exists learning_assessment_responses_question_id_idx on public.learning_assessment_responses(question_id);
create index if not exists learning_certificates_course_id_idx on public.learning_certificates(course_id);
create index if not exists learning_content_review_log_reviewer_id_idx on public.learning_content_review_log(reviewer_id);
create index if not exists learning_courses_created_by_idx on public.learning_courses(created_by);
create index if not exists learning_courses_updated_by_idx on public.learning_courses(updated_by);
create index if not exists learning_enrollments_course_id_idx on public.learning_enrollments(course_id);
create index if not exists learning_lessons_created_by_idx on public.learning_lessons(created_by);
create index if not exists learning_lessons_human_approved_by_idx on public.learning_lessons(human_approved_by);
create index if not exists learning_lessons_updated_by_idx on public.learning_lessons(updated_by);
create index if not exists learning_progress_last_assessment_attempt_id_idx on public.learning_progress(last_assessment_attempt_id);
create index if not exists learning_progress_lesson_id_idx on public.learning_progress(lesson_id);