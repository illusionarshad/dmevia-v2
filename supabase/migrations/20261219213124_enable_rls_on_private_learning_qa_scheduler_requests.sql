-- Keep the internal Learning Hub QA scheduler queue inaccessible to client roles.
-- No client policies are intentionally created; privileged SECURITY DEFINER automation owns access.
ALTER TABLE private.learning_qa_scheduler_requests ENABLE ROW LEVEL SECURITY;
