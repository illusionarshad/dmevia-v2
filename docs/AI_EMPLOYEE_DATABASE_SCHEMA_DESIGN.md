# DMEvia Regulatory Intelligence Database — Schema Design v1.1

**Date:** 2 December 2026  
**Status:** Revised detailed design for review; not deployed. v1.1 incorporates DOS-first assessment, storage/admin security decisions and schema-review corrections.  
**Target:** Supabase PostgreSQL, isolated private schema `dmevia_intel`.

## 1. Decisions already approved

1. Keep regulatory-intelligence data in a separate private schema in the existing Supabase project initially.
2. The AI Employee may monitor, research, extract, compare, explain, draft and test. A human must approve a material rule activation or public-facing regulatory publication.
3. Design nationwide from day one: all 50 states and applicable US territories. Verified content onboarding may be staged.
4. Do not alter existing production Rule Radar, supplier, subscription or authentication tables as part of this milestone.

This document is a proposed schema, not an instruction to run it in production.

## 2. Design principles

- **Evidence before interpretation:** every material extracted fact and rule proposal must point to preserved source evidence.
- **Immutable history:** never overwrite a source version, policy version, approved rule version, review decision or audit event. Supersede it with a new record.
- **Effective-date aware:** publication date, revision date, effective-from and effective-to are separate concepts.
- **Nationwide scope:** geography and payer programme are explicit reference data, not hard-coded assumptions.
- **Deterministic evaluation:** approved rules are structured, versioned data. An LLM may assist analysis and explanation but cannot invent executable conditions at assessment time.
- **Fail safely:** ambiguous payer, jurisdiction, code, date or source relationship produces Needs Verification, not a guess.
- **Minimum necessary data:** this intelligence layer does not need patient names, dates of birth, member IDs or other direct identifiers.
- **Separate product workflows:** Rule Radar, Coverage Radar and Biller Radar consume approved shared intelligence but retain distinct workflows and outputs.

## 3. Schema boundary and access model

Create `dmevia_intel` as a non-exposed PostgreSQL schema. Do not add it to Supabase's exposed Data API schemas.

Recommended access model:
- `anon`: no schema usage or table privileges.
- `authenticated`: no direct schema usage or table privileges.
- `service_role`: schema usage and only the table privileges needed by trusted server-side Edge Functions / backend jobs.
- Human admin actions go through authenticated server-side endpoints that independently verify the user's admin status against the existing trusted admin record. Do not trust user-editable metadata or a client-supplied role.
- Enable RLS on every table as defence in depth. Since the schema is private and direct client access is denied, do not create broad client-facing RLS policies.
- Keep source files and large snapshots in a **private Storage bucket**; database rows hold object paths, hashes and metadata. No public bucket.
- Keep secrets and source credentials in Supabase secrets, never in tables or frontend code.

A private schema is not a substitute for privileges, RLS, server-side authorization, or secure storage policies. Confirm the project's Data API and Storage configuration before implementation.

## 3.1 Assessment date model — DOS-first, version-aware intelligence

The policy engine must never confuse the date a service occurred with the date a biller later enters or checks the claim.

Every product assessment workflow must preserve at least:
- `date_of_service` (DOS): the service/equipment date supplied for the claim or coverage inquiry.
- `assessed_at`: server-generated timestamp recording when DMEvia performed the assessment.
- `claim_submission_date` or other workflow-specific dates when supplied and relevant.
- The source/rule version IDs actually evaluated and the evaluator version.

For coverage, medical-necessity, coding and documentation rules whose controlling policy is keyed to the DOS, resolve the policy, LCD/Policy Article revision, HCPCS code set and applicable effective-date version against the DOS—not `assessed_at`. Example: a service furnished in August 2026 and checked in February 2027 must ordinarily be assessed using the policy/code versions applicable to August 2026, even if a newer revision took effect in January 2027.

**Do not force every rule to use DOS.** Some requirements are triggered by a different event/date (for example, order date, delivery date, prior-authorization date, claim submission date, or a statutory filing deadline). Each structured rule must declare its `date_basis` / triggering event and the evaluator must use the date required by that rule. If the required trigger date is missing or ambiguous, return **Needs verification** rather than silently substituting the assessment date.

Product-specific assessment records should be kept in their own workflow/data boundary, not mixed into the immutable source registry. At minimum, an assessment run must retain its input dates, payer/program, plan where applicable, service location, HCPCS/modifiers, the exact policy/rule/code-set versions evaluated, per-rule result and evidence references, evaluator version, and `assessed_at`. Re-running a claim later creates a new assessment run; it must not overwrite the prior result.

## 3.2 Source storage and administrator authorization

### Private source archive
Use a **private Supabase Storage bucket** for the first implementation, subject to the following controls:
- Keep the bucket private; never publish source snapshots through public object URLs.
- No direct browser upload, listing, download, update or delete access for `anon` or ordinary `authenticated` users.
- Access source objects only through trusted server-side Edge Functions after authentication and admin authorization where a human action is involved.
- Use unique, version-specific object paths; never overwrite an existing captured version. Store SHA-256 and metadata in the database and verify the object checksum after capture.
- Treat Storage as access-controlled, not inherently immutable: application logic must be create-only; restrict mutation/deletion paths, retain backups, and periodically verify stored hashes.
- Generate short-lived signed URLs only after a server-side authorization check, and only when an administrator needs to view a source artifact.
- Keep raw capture, extracted text, parser output and AI interpretation as separate objects/records with independent hashes and version metadata.

CMS source documents are generally public at origin, but DMEvia's captured archive is a controlled evidence record. Public origin availability does not justify making DMEvia's archive public.

### Admin authorization for privileged endpoints
Every human-facing privileged Edge Function must:
1. Keep platform JWT verification enabled (`verify_jwt = true`) for user-session endpoints.
2. Validate the caller's Supabase Auth identity server-side and obtain the authenticated user's immutable `auth.uid()`.
3. Use a Supabase client carrying the caller's verified user JWT to select the caller's own row from `public.dmevia_admins`; rely on the table's existing own-row RLS policy. The current production inspection confirmed an authenticated SELECT grant and policy `user_id = auth.uid()`. Require a matching row with `role = 'admin'`. Do not trust `user_metadata`, client-supplied role fields, email address alone, or a role asserted by the browser.
4. Reject non-admins before any privileged read/write or signed-URL creation.
5. Record the authenticated admin user ID, action, target record, timestamp and outcome in the audit log.
6. Keep the service-role/secret key exclusively in server-side secrets; never return it or use it in browser code.

For endpoints that are strictly internal scheduled jobs, use a separate machine-to-machine authentication path with a high-entropy secret or platform-supported workload identity, rotate credentials, and still record the job identity. Do not weaken user-session JWT verification on admin endpoints to accommodate scheduled jobs.

The existing `public.dmevia_admins` table has `user_id` (UUID primary key) and a constrained `role = 'admin'` value, with RLS enabled. Read-only production inspection confirmed the authenticated role can SELECT and is restricted by the own-row policy `user_id = auth.uid()`; no anon SELECT grant was observed. Reuse it as the admin source of truth; do not create a second admin roster for this feature. Re-check the policy and grants during implementation before relying on them.

### Private schema boundary
Keep `dmevia_intel` out of exposed Data API schemas and do not grant schema/table access to `anon` or `authenticated`. Grant only the access required to trusted backend execution. Enable RLS on all tables as defence in depth, even though direct client access is denied. Supabase's Data API grant defaults changed during 2026, so migrations must state intended grants explicitly rather than assume project defaults.


## 4. Reference and applicability tables

### 4.1 `dmevia_intel.jurisdictions`
One row per US state, DC and applicable territory, plus separately modelled Medicare contractor service jurisdictions where needed.
- `id` uuid primary key
- `code` text unique (USPS state/territory code or controlled internal code)
- `name` text
- `jurisdiction_type` text (state, district, territory, contractor_service_area)
- `country_code` text default 'US'
- `is_active` boolean
- `valid_from`, `valid_to` date nullable
- `metadata` jsonb

Do not treat a DME MAC jurisdiction as synonymous with a state. Model contractor service areas explicitly and date-version mappings if boundaries change.

### 4.2 `dmevia_intel.jurisdiction_assignments`
Immutable, date-effective mapping between a geographic service location and a contractor service jurisdiction. This is distinct from the geography and contractor-jurisdiction identities in `jurisdictions`.
- `id` uuid primary key
- `geography_jurisdiction_id` uuid references jurisdictions (state, district or territory)
- `contractor_jurisdiction_id` uuid references jurisdictions (contractor_service_area)
- `valid_from`, `valid_to` date nullable
- `source_document_version_id` uuid references source_document_versions
- `source_locator` text
- `verification_status` text (unverified, verified, disputed)
- `captured_at` timestamptz
- `metadata` jsonb

Require source-backed, non-overlapping effective assignments for each geographic location where the authoritative mapping supports a single assignment. Preserve historical assignments; never update an old row in place. If the official mapping is ambiguous or a historical assignment cannot be established, the resolver returns **Needs verification**.

### 4.3 `dmevia_intel.payer_programs`
Controlled payer/programme taxonomy.
- `id` uuid primary key
- `code` text unique (for example ORIGINAL_MEDICARE, MEDICARE_ADVANTAGE, MEDICAID, COMMERCIAL)
- `name` text
- `parent_id` uuid nullable self-reference
- `requires_plan_specific_policy` boolean
- `is_active` boolean
- `metadata` jsonb

Specific insurers and plans can be added in a later payer/plan registry. Do not treat a payer brand alone as a coverage policy.

### 4.4 `dmevia_intel.hcpcs_codes`
Stable identity for an HCPCS code, independent of quarterly code-set revisions.
- `id` uuid primary key
- `code` text unique
- `created_at` timestamptz
- `metadata` jsonb

### 4.5 `dmevia_intel.hcpcs_code_versions`
Immutable quarterly/reference versions for each code. This is required because a code's description, status or lifecycle metadata may change while the code identity remains the same.
- `id` uuid primary key
- `hcpcs_code_id` uuid references hcpcs_codes
- `source_document_version_id` uuid references source_document_versions
- `short_description` text
- `long_description` text nullable
- `effective_from`, `effective_to` date nullable
- `status` text (active, discontinued, revised, other controlled values)
- `created_at` timestamptz
- unique constraint on code identity + source document version

At evaluation time, resolve the HCPCS code version effective for the rule's applicable date basis. Never overwrite a previous quarterly code version.

## 5. Source registry and preservation

### 5.1 `dmevia_intel.sources`
The allowlisted source catalogue.
- `id` uuid primary key
- `name` text
- `canonical_domain` text
- `base_url` text
- `authority_type` text (CMS, DME_MAC, FEDERAL_REGISTER, FDA, STATE_MEDICAID, PAYER, OTHER)
- `authority_level` text / controlled value
- `jurisdiction_id` uuid nullable
- `payer_program_id` uuid nullable
- `is_official` boolean
- `is_enabled` boolean
- `check_frequency_minutes` integer
- `last_checked_at`, `next_check_at` timestamptz
- `configuration` jsonb (non-secret parsing and monitoring configuration only)
- `created_at`, `updated_at` timestamptz

### 5.2 `dmevia_intel.source_checks`
Append-only record of every source monitoring attempt.
- `id` uuid primary key
- `source_id` uuid references sources
- `started_at`, `finished_at` timestamptz
- `status` text (success, no_change, changed, failed, blocked)
- `http_status` integer nullable
- `etag`, `last_modified` text nullable
- `discovered_count`, `new_count`, `changed_count` integer
- `error_code`, `error_summary` text nullable
- `run_id` uuid nullable references ai_jobs
- `details` jsonb

### 5.3 `dmevia_intel.source_documents`
Logical identity of a document independent of its revisions.
- `id` uuid primary key
- `source_id` uuid references sources
- `external_document_id` text nullable
- `document_type` text (NCD, LCD, POLICY_ARTICLE, MANUAL, TRANSMITTAL, REGULATION, FEE_SCHEDULE, BULLETIN, OTHER)
- `title` text
- `canonical_url` text
- `first_seen_at`, `last_seen_at` timestamptz
- `current_version_id` uuid nullable
- `status` text (active, withdrawn, superseded, unavailable)
- unique constraint on source + external ID when external ID exists; canonical URL deduplication also required.

### 5.4 `dmevia_intel.source_document_versions`
Immutable captured versions.
- `id` uuid primary key
- `document_id` uuid references source_documents
- `version_label` text nullable
- `published_at`, `revised_at`, `effective_from`, `effective_to` timestamptz/date as appropriate
- `captured_at` timestamptz
- `content_type` text
- `storage_bucket`, `storage_path` text
- `extracted_text_path` text nullable
- `content_sha256` text
- `etag`, `last_modified` text nullable
- `change_summary` text nullable
- `capture_status` text
- unique constraint on document + content hash

Store binary/original material and large extracted text in private Storage, not oversized database columns. Retain exact URL, capture time and hash.

## 6. Policy intelligence and evidence

### 6.1 `dmevia_intel.policies`
Stable identity for a policy across revisions.
- `id` uuid primary key
- `policy_type` text (NCD, LCD, POLICY_ARTICLE, MANUAL_SECTION, REGULATION, OTHER)
- `policy_identifier` text
- `title` text
- `issuing_authority` text
- `source_id` uuid references sources
- `source_document_id` uuid references source_documents
- `status` text
- `created_at`, `updated_at` timestamptz
- unique constraint on issuing authority + policy type + policy identifier

### 6.2 `dmevia_intel.policy_versions`
Immutable policy revisions and extracted interpretation state.
- `id` uuid primary key
- `policy_id` uuid references policies
- `source_document_version_id` uuid references source_document_versions
- `version_label` text
- `publication_date`, `revision_date` date nullable
- `effective_from`, `effective_to` date nullable
- `withdrawn_at` timestamptz nullable
- `extraction_status` text (pending, extracted, needs_review, failed)
- `structured_summary` jsonb
- `extraction_model`, `prompt_version` text nullable
- `created_at` timestamptz
- unique constraint on policy + source document version

### 6.3 `dmevia_intel.policy_relationships`
Explicit links between policy identities or versions.
- `id` uuid primary key
- `from_policy_id`, `to_policy_id` uuid references policies
- `relationship_type` text (associated_with, implements, supplements, supersedes, replaces, references, conflicts_with)
- `from_version_id`, `to_version_id` uuid nullable references policy_versions
- `evidence_id` uuid nullable references policy_evidence
- `valid_from`, `valid_to` date nullable
- `relationship_status` text (asserted, verified, disputed, retired)
- `created_at` timestamptz

This is where an LCD and its associated Policy Article are linked. Do not encode a simplistic universal NCD-over-LCD rule; preserve the stated relationship and evidence.

### 6.4 `dmevia_intel.policy_scopes`
Scope assertions for an individual policy version.
- `id` uuid primary key
- `policy_version_id` uuid references policy_versions
- `payer_program_id` uuid nullable references payer_programs
- `jurisdiction_id` uuid nullable references jurisdictions
- `scope_type` text (national, contractor, state, plan, payer_specific)
- `scope_description` text
- `valid_from`, `valid_to` date nullable
- `verification_status` text (unverified, verified, disputed)
- `evidence_id` uuid nullable references policy_evidence
- `attributes` jsonb

### 6.5 `dmevia_intel.policy_scope_codes`
Many-to-many mapping between policy scopes and HCPCS codes/code groups.
- `policy_scope_id` uuid references policy_scopes
- `hcpcs_code_id` uuid references hcpcs_codes
- `code_relation` text (included, excluded, conditional)
- composite primary key on policy scope + HCPCS code

### 6.6 `dmevia_intel.policy_evidence`
Traceable evidence passage supporting a policy fact, relationship or interpretation.
- `id` uuid primary key
- `policy_version_id` uuid references policy_versions
- `source_document_version_id` uuid references source_document_versions
- `locator_type` text (page, section, paragraph, table, URL_fragment)
- `locator_value` text
- `passage_text` text
- `passage_sha256` text
- `evidence_purpose` text
- `captured_at` timestamptz
- `verification_status` text (unverified, verified, disputed)
- `verified_by` uuid nullable
- `verified_at` timestamptz nullable

## 7. Canonical rules engine

### 7.1 `dmevia_intel.rules`
Stable identity for an executable or advisory rule.
- `id` uuid primary key
- `rule_key` text unique
- `rule_family` text (coverage, medical_necessity, documentation, coding, prior_authorization, supplier, billing)
- `title` text
- `description` text
- `lifecycle_status` text (draft, approved, retired)
- `created_at`, `updated_at` timestamptz

### 7.2 `dmevia_intel.rule_versions`
Immutable version of a rule.
- `id` uuid primary key
- `rule_id` uuid references rules
- `version_number` integer
- `status` text (proposed, in_review, approved, rejected, scheduled, active, superseded, retired)
- `effective_from`, `effective_to` date nullable (the approved rule version's active interval)
- `date_basis` text (for example DOS, order_date, delivery_date, authorization_date, claim_submission_date)
- `date_basis_config` jsonb nullable (versioned details for rules with more than one trigger date)
- `condition_schema_version` text
- `conditions_json` jsonb
- `outcome_json` jsonb
- `exceptions_json` jsonb
- `dependencies_json` jsonb
- `human_explanation` text
- `created_from_proposal_id` uuid nullable
- `approved_by` uuid nullable
- `approved_at` timestamptz nullable
- `activated_at` timestamptz nullable
- `supersedes_version_id` uuid nullable references rule_versions
- unique constraint on rule + version number

The JSON condition format must be formally specified, validated against a versioned JSON Schema, and interpreted by a deterministic evaluator. Never execute arbitrary SQL, code, or LLM-generated scripts from these fields.

### 7.3 `dmevia_intel.rule_scopes`
Canonical scope dimensions for rule versions. Do not duplicate payer/jurisdiction scope columns on `rule_versions`; this table is the single source of truth for rule scope.
- `id` uuid primary key
- `rule_version_id` uuid references rule_versions
- `payer_program_id` uuid nullable references payer_programs
- `jurisdiction_id` uuid nullable references jurisdictions
- `scope_type` text
- `attributes` jsonb
- `valid_from`, `valid_to` date nullable

### 7.4 `dmevia_intel.rule_scope_codes`
HCPCS code mapping for a rule scope.
- `rule_scope_id` uuid references rule_scopes
- `hcpcs_code_id` uuid references hcpcs_codes
- `code_relation` text (included, excluded, conditional)
- composite primary key on rule scope + HCPCS code

### 7.5 `dmevia_intel.rule_evidence`
Connects each rule version to the exact evidence it relies on.
- `rule_version_id` uuid references rule_versions
- `policy_evidence_id` uuid references policy_evidence
- `evidence_role` text (supports, limits, exception, context)
- composite primary key on rule version + evidence + role

### 7.6 `dmevia_intel.rule_tests`
Versioned expected scenarios for a rule family or specific rule.
- `id` uuid primary key
- `rule_id` uuid nullable references rules
- `test_key` text unique
- `description` text
- `input_fixture` jsonb
- `expected_result` jsonb
- `test_type` text (unit, applicability, effective_date, regression, negative)
- `is_required_for_activation` boolean
- `created_at` timestamptz

### 7.7 `dmevia_intel.rule_test_runs`
Immutable results of executing tests against a specific proposed/approved rule version.
- `id` uuid primary key
- `rule_version_id` uuid references rule_versions
- `test_id` uuid references rule_tests
- `run_at` timestamptz
- `result` text (passed, failed, error, skipped)
- `actual_result` jsonb
- `failure_detail` text nullable
- `evaluator_version` text
- `run_id` uuid nullable references ai_jobs

Activation must be blocked if required tests fail, are missing, or were run against a different rule version/evaluator contract.

## 8. AI Employee workflow, review and audit

### 8.1 `dmevia_intel.ai_jobs`
Tracks a bounded unit of AI Employee work.
- `id` uuid primary key
- `job_type` text (monitor_source, capture_document, extract_policy, resolve_applicability, propose_rule, run_tests, prepare_rule_radar_item)
- `status` text (queued, running, succeeded, needs_review, failed, cancelled)
- `source_id`, `source_document_id`, `policy_version_id` uuid nullable
- `idempotency_key` text unique
- `started_at`, `finished_at` timestamptz nullable
- `model_name`, `prompt_version` text nullable
- `input_summary`, `output_summary` jsonb
- `error_code`, `error_summary` text nullable
- `created_at` timestamptz

### 8.2 `dmevia_intel.rule_proposals`
AI- or staff-created proposed rule change.
- `id` uuid primary key
- `proposal_type` text (new_rule, new_version, amend, retire)
- `rule_id` uuid nullable references rules
- `proposed_rule_payload` jsonb
- `rationale` text
- `impact_summary` jsonb
- `status` text (draft, testing, awaiting_review, changes_requested, approved, rejected, withdrawn)
- `ai_job_id` uuid nullable references ai_jobs
- `created_at`, `updated_at` timestamptz

### 8.3 `dmevia_intel.review_decisions`
Append-only record of each human review decision.
- `id` uuid primary key
- `proposal_id` uuid references rule_proposals
- `reviewer_user_id` uuid references auth.users
- `decision` text (approved, rejected, changes_requested)
- `comments` text
- `decided_at` timestamptz
- `rule_version_id` uuid nullable references rule_versions

A later review may create another decision row; never overwrite the previous decision.

### 8.4 `dmevia_intel.audit_events`
Append-only event log for sensitive workflow changes.
- `id` uuid primary key
- `event_type` text
- `actor_type` text (system, ai, user, service)
- `actor_user_id` uuid nullable references auth.users
- `entity_type` text
- `entity_id` uuid
- `occurred_at` timestamptz
- `correlation_id` uuid nullable
- `before_state`, `after_state` jsonb nullable
- `reason` text
- `metadata` jsonb

Do not allow ordinary application roles to update or delete audit events.

## 9. Key relationships

- One source has many source checks and logical source documents.
- One source document has many immutable captured document versions.
- One policy has many policy versions; each policy version points to a captured source document version.
- Policy versions have scopes, evidence and explicit relationships to other policies.
- Policy scopes map to payer programmes, jurisdictions and HCPCS codes.
- One rule has many immutable rule versions.
- Each rule version has scopes, HCPCS mappings, supporting policy evidence and test results.
- AI jobs may create proposals; proposals may become reviewed rule versions.
- Review decisions and audit events preserve the complete decision history.

## 10. Indexing and data integrity

Add indexes after confirming the actual query patterns. Expected initial indexes:
- Every foreign key column used for joins.
- `sources(is_enabled, next_check_at)`.
- `source_checks(source_id, started_at desc)`.
- `source_documents(source_id, canonical_url)` and external document ID.
- `source_document_versions(document_id, captured_at desc)` and unique document/hash.
- `policies(policy_type, policy_identifier)`.
- `policy_versions(policy_id, effective_from, effective_to)`.
- `policy_scopes(payer_program_id, jurisdiction_id)`.
- `rule_versions(rule_id, status, effective_from, effective_to)`.
- `rule_scopes(payer_program_id, jurisdiction_id)`.
- `rule_proposals(status, created_at desc)`.
- `ai_jobs(status, created_at)`.
- `audit_events(entity_type, entity_id, occurred_at desc)`.

Use database constraints for controlled status values, non-empty identifiers, valid date ranges and unique version numbers. Use exclusion constraints or carefully designed checks where overlapping active effective periods would be invalid. Do not create speculative indexes without measuring.

## 11. Workflow and activation gates

1. A scheduled monitor creates a source check.
2. A detected new/changed document is captured as a new immutable document version.
3. Extraction creates a policy version and evidence passages; uncertain extraction is flagged.
4. Applicability resolution records why sources/scopes are included or excluded.
5. AI creates a rule proposal referencing policy evidence.
6. Deterministic schema validation and required regression tests run.
7. A human reviewer sees source evidence, old/new rule diff, scope, effective dates, test results and impact.
8. Approval creates an immutable approved rule version. Activation is separately scheduled or performed by a controlled publisher.
9. The publisher records an audit event and exposes the approved version to product services.
10. Rule Radar draft creation is separate from public publication and retains its existing review workflow until deliberately integrated.

No material rule is activated merely because the AI job succeeded or a proposal was created.

## 12. Implementation phases

**Phase 1 — Foundation**
- Create private schema and reference tables.
- Create source registry, checks, documents and immutable document versions.
- Configure private Storage bucket and backend-only access.
- Verify isolation from existing production tables.

**Phase 2 — Policy knowledge**
- Create policies, policy versions, relationships, scopes and evidence.
- Load a small, authoritative Original Medicare DMEPOS policy sample.
- Validate effective dates and source traceability.

**Phase 3 — AI Employee control plane**
- Create jobs, proposals, review decisions and audit events.
- Connect monitoring and extraction workflows.
- Add human review interface through server-side authorization.

**Phase 4 — Rules engine**
- Use the versioned condition JSON Schema in `schemas/rule-condition-v1.0.schema.json` and complete semantic validation against the approved fact catalogue.
- Create rules, rule versions, scope mappings, evidence links and tests.
- Implement deterministic evaluator and activation gates.

**Phase 4A — Assessment history**
- Create the separate private `dmevia_assess` schema only after the assessment-run model and retention/security decisions are approved.
- Create append-only assessment runs, per-rule result rows and evidence references.
- Verify historical reproducibility with DOS-versus-assessment-date and non-DOS trigger scenarios.

**Phase 5 — Nationwide applicability**
- Load validated DME MAC service area mappings and policy catalogues.
- Add plan/state-specific coverage data progressively.
- Test Original Medicare, Medicare Advantage, Medicaid and commercial paths separately.

## 13. Items to settle before SQL implementation

Resolved in the accompanying source/pilot decision record and v1.1 schema review:
1. DME MAC mapping: policy-specific CMS MCD contractor scope plus current CMS MAC references, captured and versioned; state/territory assignments are stored in `jurisdiction_assignments`.
2. HCPCS: CMS HCPCS Quarterly Update public-use files, weekly discovery checks and ingestion when a new quarterly release is published; historical code versions are retained.
3. Pilot: Original Medicare FFS home oxygen and oxygen equipment, with test outcomes to be signed off by a qualified DME policy SME.
4. Source archive: private Supabase Storage bucket with create-only version paths, checksums, backups and short-lived admin-authorized access.
5. Admin authorization: verified user JWT, then caller-scoped lookup of the user's own `public.dmevia_admins` row under its existing RLS policy; privileged work only after that check.
6. Rule-condition structure: formal JSON Schema Draft 2020-12 committed at `schemas/rule-condition-v1.0.schema.json`; schema meta-validation and positive/negative fixture checks documented in the rule-condition contract.
7. Assessment history: separate private `dmevia_assess` schema proposed in `docs/AI_EMPLOYEE_ASSESSMENT_RUN_MODEL_V1.md`, with append-only assessment runs, per-rule results and evidence references. It remains a separate product-assessment boundary, not part of the 24-table `dmevia_intel` source/rules schema.
8. Still open before implementation: initial fact/date-event catalogues, runtime semantic validation, exact SQL constraints and foreign-key creation order, date-overlap constraints, index plan, retention policy, canonical serialization/hash test vectors, evaluator implementation and migration/rollback review.

## 14. Explicit non-goals for this migration

- No edits to existing `public.rule_radar_content`, supplier, subscription or billing tables.
- No change to live Rule Radar pricing.
- No public Data API exposure of the intelligence schema.
- No patient/member PHI intake.
- No automatic activation or public publishing of AI-generated rules.
- No claim that the full AI Employee exists until end-to-end tests demonstrate it.

**Approval checkpoint:** Review this design before any SQL DDL, storage bucket creation, grants, policies, Edge Functions or production migrations are executed.


## 15. Schema review corrections (v1.1)

The pre-implementation review identified two versioning gaps and one scope-normalisation issue; these are corrected in v1.1:
1. **HCPCS history:** a single row per HCPCS code cannot preserve quarterly changes to descriptions/status. The model now separates stable `hcpcs_codes` identities from immutable `hcpcs_code_versions`.
2. **DME MAC geographic mapping:** the geography and contractor-service-area records alone do not preserve dated state/territory-to-contractor assignments. The model now includes immutable `jurisdiction_assignments` with effective dates and captured official-source evidence.
3. **Rule scope duplication:** payer and jurisdiction fields are removed from `rule_versions`; `rule_scopes` is the canonical scope source, avoiding conflicting duplicate scope values.
4. **Date trigger:** each rule version now declares its `date_basis` (and optional `date_basis_config`) so the evaluator can use DOS or another rule-specific triggering date without conflating it with `assessed_at`.

The logical table count is now 24. This remains a design document only. Before SQL, the next review must check constraints, foreign-key creation order for cyclic references, date-range overlap rules, index needs and a migration/rollback plan. Product-specific assessment-run tables remain a separate workflow design decision and are not silently added to this intelligence schema.
