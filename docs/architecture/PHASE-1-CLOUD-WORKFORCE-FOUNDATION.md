# DMEVIA Phase 1 — Cloud Workforce Foundation

Status: Approved design baseline; implementation not yet deployed.
Blueprint: DMEVIA Master Development Blueprint v1.0.
Scope: Phase 1 infrastructure and architecture. This document does not authorize paid services, PHI processing, production migration, or production deployment.

## 1. Architecture decisions

### 1.1 Control plane and execution plane
- Supabase remains the durable coordination and application-data plane during the initial migration.
- The cloud execution plane hosts stateless worker replicas and model-serving capacity.
- The Workforce Manager is deterministic control software. It owns task eligibility, priority/fairness, worker capacity, leases, retries, deadlines, and recovery decisions. It does not perform regulatory interpretation.
- The Automation Orchestrator is a separate deterministic service. It owns scheduled workflows, dependency ordering, checkpoints, idempotency keys, run state, and recovery. It does not replace the Workforce Manager.
- AI employees are stateless task executors. They receive bounded, versioned task envelopes and return structured results with evidence references.
- A shared inference service is preferred initially. Five employees are logical worker identities/replicas, not five separately provisioned model servers.

### 1.2 Initial topology
1. Supabase production project: existing durable coordination and current application backend; no schema changes in this design step.
2. Development environment: synthetic/non-PHI data, isolated credentials and queues.
3. Staging environment: production-like configuration, synthetic data, test source registry.
4. Production environment: enabled only after security, privacy, operational, and acceptance gates.
5. Cloud worker pool: begin with one non-PHI worker; scale to five replicas after measured correctness and concurrency tests.
6. Model endpoint: version-pinned Gemma serving endpoint behind an internal authenticated API; no public unauthenticated inference endpoint.
7. Control services: Workforce Manager and Automation Orchestrator, each with active/standby deployment and leader lease/fencing.

## 2. Task contract

Every task envelope must include:
- task_id (UUID), idempotency_key, task_type, schema_version
- priority_class, created_at, not_before, deadline
- input_reference (not raw PHI in queue metadata)
- source/document identifiers and immutable content hash where applicable
- required_capabilities and model/prompt version constraints
- attempt_count, max_attempts, lease_owner, lease_expiry
- trace_id and parent_workflow_id

Every result must include:
- task_id, idempotency_key, schema_version
- status: completed | retryable_failure | terminal_failure | needs_review
- structured_payload and validation_errors
- evidence references, source hashes, effective-date/jurisdiction context when regulatory
- model identifier, prompt version, tool versions, execution timestamps
- confidence/uncertainty and explicit missing/conflicting evidence markers

A worker must not create externally visible regulatory publications or supplier/customer notifications. Those remain disabled unless a separately approved, gated workflow explicitly permits them.

## 3. Lease, idempotency, and recovery rules
- Claim work atomically; a task may have only one current valid lease.
- Every state-changing operation checks task_id, lease owner, and unexpired lease.
- Renew leases while work is active; never assume a worker is alive from registration alone.
- Use bounded exponential retry with jitter for transient failures.
- Terminal failures move to a dead-letter/review state with machine-readable reason.
- A stale lease may be reclaimed only after expiry; use fencing tokens or monotonically increasing attempt/lease generation to reject late writes.
- Persist checkpoints at workflow boundaries; resuming must be safe and idempotent.
- Manager/orchestrator failover must not duplicate side effects. External side effects require an outbox plus idempotency key and explicit policy gate.
- Queue fairness: weighted priority classes with aging; enforce maximum wait and prevent starvation.

## 4. Worker roles and scaling
Five logical AI employees should be assigned by capability, not hard-coded machine identity:
1. Regulatory discovery/retrieval support.
2. Regulatory document analysis.
3. Independent regulatory verification.
4. Claim evidence assessment.
5. Quality review/consolidation.

The deterministic manager schedules these capabilities to available replicas. Initially, one worker process can support multiple capability classes in development. Production replicas scale independently according to queue depth, oldest-task age, model latency, and error rate.

## 5. Inference service
- Use a pinned Gemma model build and immutable model artifact digest.
- Start with one shared serving pool and bounded concurrency.
- Separate model serving from task orchestration; worker crashes must not restart the model.
- Apply request deadlines, token/context limits, structured-output validation, and per-tenant rate limits.
- Record model/prompt versions and inference telemetry, not sensitive prompt contents.
- Benchmark on the actual regulatory-analysis workload before selecting GPU size or concurrency.
- No PHI is sent to an inference provider until contractual and technical privacy requirements are approved and verified.

## 6. Security and privacy gates
- Least-privilege service identities; separate secrets per environment.
- Device/worker authentication with rotation and revocation.
- Restrict private database access to server-side roles and audited RPCs.
- Review every SECURITY DEFINER function for authorization, safe search_path, argument validation, and grants.
- Enable leaked-password protection and resolve Supabase security advisor findings.
- Do not place PHI in logs, traces, task metadata, analytics, or test fixtures.
- Confirm applicable BAA, HIPAA configuration, retention, region, subprocessors, and incident-response terms before PHI processing.
- Keep current claim/report retention constraints from the Master Blueprint.

## 7. Deployment stages and acceptance gates

### Stage A — local/CI-independent development
- Unit tests for task state machine, lease ownership, idempotency, retries, fairness, and result validation.
- Use synthetic regulatory documents and synthetic claims only.
- No GitHub Actions dependency; tests can run locally or in a separately approved runner.

### Stage B — one cloud worker, non-PHI
- Authenticated worker registration and heartbeat.
- Atomic claim/renew/complete/fail lifecycle.
- Lease expiry and stale-result rejection.
- Restart recovery and duplicate-delivery tests.
- No production queue consumption.

### Stage C — manager and orchestrator
- Active/standby with leader fencing.
- Scheduled workflow checkpoints and idempotent replay.
- Queue fairness and starvation tests.
- Failure injection for worker, manager, orchestrator, database, and model endpoint.

### Stage D — five workers
- Five concurrent worker identities/replicas.
- Verify no duplicate valid leases and no lost tasks.
- Measure throughput, p50/p95 latency, oldest-task age, retry rate, and cost per completed task.
- Scale inference separately from worker count.

### Stage E — production readiness
- Security/privacy sign-off, BAA/hosting confirmation where applicable.
- Backups and restore drill.
- Monitoring/alerting and incident runbooks.
- Regulatory accuracy regression suite passes.
- Human review and publication controls verified.
- Explicit production release gate.

## 8. Current verified baseline and gaps

Verified from live Supabase audit:
- Existing Supabase project is in ap-northeast-1.
- Private regulatory tables, analysis runs/units, device registry, and task queues exist.
- Mobile AI Bridge authenticates a device token, checks capabilities, and delegates task lifecycle operations to database RPCs.
- The current database contains lease, retry, and idempotency fields in worker/task structures.
- Scheduled source-discovery and document-retrieval functions have active cron schedules; 28 cron executions in the previous 24 hours were recorded as succeeded.
- The document retrieval path explicitly records verification status and does not create AI tasks or publish results.
- Regulatory analysis finalization sets review_required and pending_human_review; publication is disabled in the bridge response.

Not yet verified / missing:
- No deployed five-replica cloud AI workforce.
- No independent cloud Workforce Manager service.
- No independent Automation Orchestrator service with active/standby.
- No shared Gemma cloud inference endpoint.
- No proven staging/production separation for the cloud worker plane.
- Security review of all privileged RPCs and Edge Function authentication is incomplete.
- No verified HIPAA/BAA-ready configuration for PHI processing.
- Existing mobile device registration does not prove current worker availability.

## 9. Immediate engineering work order
1. Complete security review of all privileged Mobile AI Bridge RPCs and the bridge's device authentication function.
2. Define the worker API contract and state machine as executable tests.
3. Implement a cloud worker in an isolated development environment using synthetic data.
4. Validate queue lease fencing, retries, idempotency, and restart recovery.
5. Implement deterministic Workforce Manager.
6. Implement separate Automation Orchestrator with durable checkpoints and standby.
7. Add shared Gemma inference behind an authenticated internal endpoint.
8. Scale from one to five replicas and benchmark.
9. Only then prepare production migration and privacy readiness review.

## 10. Explicit exclusions
This design step makes no production database changes, creates no cloud resources, starts no paid services, processes no PHI, and changes no customer-facing behavior.
