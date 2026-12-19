-- Defense in depth: block direct client-role access to the private QA scheduler queue.
-- No client policies are created. Trusted SECURITY DEFINER scheduler routines continue
-- to operate through their owner privileges.
ALTER TABLE private.learning_qa_scheduler_requests ENABLE ROW LEVEL SECURITY;
