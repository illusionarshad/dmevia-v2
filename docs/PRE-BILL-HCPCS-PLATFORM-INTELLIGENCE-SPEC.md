# DMEvia Pre-Bill HCPCS Quick-Check & Billing Platform Intelligence
**Product specification — 2027-01-01**

## Product promise
An independent, source-grounded pre-bill review assistant for DME/HME suppliers. It helps staff identify coding, coverage, authorization, order and documentation issues before claim submission. It complements—not replaces—the supplier's billing platform, payer guidance, qualified billing review or official Medicare policy.

## 1. Core review inputs
- HCPCS code(s), modifiers (optional), quantity/frequency and rental vs purchase context.
- Date of service (required for effective-date logic).
- Payer: Original Medicare, Medicare Advantage, Medicaid (state required), or commercial (payer/plan required).
- Supplier/service jurisdiction and applicable DME MAC where relevant.
- Product/therapy category and optional diagnosis context.
- Platform preference (optional): Brightree, NikoHealth, DMEWorks!, Bonafide/WellSky, CPR+, other, or no platform.
- Initial release must not request patient name, DOB, MBI, address, medical record, claim number, clinical notes or other PHI.

## 2. Deterministic rule engine first; AI as explainer
The rule engine—not an LLM guess—determines flags. It should evaluate:
1. HCPCS existence, descriptor, status and effective/termination dates from the applicable CMS quarterly HCPCS release.
2. DMEPOS fee-schedule presence and relevant payment-category/jurisdiction context (not a reimbursement quote unless all necessary inputs and current file support it).
3. Required Prior Authorization list and effective date/jurisdiction.
4. Required Face-to-Face Encounter and WOPD list, plus statutory item-specific requirements.
5. Applicable LCD, policy article, Standard Documentation Requirements and DME MAC medical-director articles.
6. Modifiers, units, frequency, rental/purchase and same/similar considerations only when authoritative, current source data supports a deterministic check.
7. Payer-specific rules only when a current, identifiable payer policy is available; otherwise clearly mark as not evaluated.

AI may explain why a verified rule matters, turn findings into a checklist, and map generic fields to a platform workflow. AI must not invent requirements, infer missing payer policies, or upgrade an unknown result to pass.

## 3. Result states
- **Pass (limited checks):** no issue found in the specific verified checks performed. Never means guaranteed coverage or payment.
- **Warning:** context is incomplete, policy varies, a manual source review is needed, or a rule is approaching an effective-date change.
- **Action required:** a verified requirement appears unmet or a code/date/context mismatch exists.
- **Not evaluated:** source unavailable, stale, conflicting, payer policy unknown, or insufficient input.

Every finding must show: rule, reason, exact applicability, source title/link, source issuer, effective date, source version/revision, last verified date, and any unresolved assumptions.

## 4. Platform intelligence — independent workflow guidance
The platform selector personalizes instructions, not the compliance result. Platform content should help users find the relevant area and understand what to compare; it must not claim to read or control their platform.

Initial platform coverage:
- **Brightree:** public product materials describe intake, eligibility, documentation, sales orders, billing/claims, denials, collections, and document workflows. Provide navigation concepts and generic crosswalks only; verify exact labels against user version/configuration.
- **NikoHealth:** public product materials describe order management, claims/RCM, authorizations, billing rules, documentation, eligibility, analytics, APIs and webhooks. Explain user-controlled checks and potential authorized API pathway only; no live integration is implied.
- **DMEWorks!:** public materials describe billing/collections, electronic claims, remittance posting, recurring claims, denials/audits and document imaging. Use generic workflow guidance; exact menus/version must be user-verified.
- **Bonafide / WellSky:** public materials describe patient intake, eligibility, billing/RCM, claim validation, remittance, inventory and third-party API capabilities. Distinguish vendor documentation from DMEvia's own analysis.
- **CPR+ and other systems:** include only after source review from vendor-owned documentation or a clearly identified user-provided manual. Never invent menu names or capabilities.

For each platform playbook, label content as:
- Vendor-documented capability (link and retrieval date);
- DMEvia independent workflow interpretation;
- User-verified menu/path (only if user confirms);
- Unknown / version-dependent.

Offer safe outputs such as a generic checklist and de-identified field-mapping template. Do not request credentials, session cookies, screen sharing, portal access, production exports or patient-level files.

## 5. Legal, trademark and security guardrails
- Use third-party product names only to identify compatibility/workflow context in plain text. Do not use vendor logos, brand styling, copied UI, proprietary manuals, screenshots or marketing claims without permission.
- Display a clear notice: “DMEvia is an independent product. References to third-party products are for identification and workflow guidance only. DMEvia is not affiliated with, endorsed by, sponsored by, or certified by those providers. Product names and marks belong to their respective owners.”
- Do not imply partnership, endorsement, certification, official integration, interoperability or access.
- Do not reverse engineer, scrape authenticated pages, automate user accounts, bypass controls, or use undocumented/private APIs.
- Any future connection must use an officially documented API or approved partner route, comply with the vendor's terms, be authorized by the account owner, and undergo security/privacy review and appropriate contractual safeguards.
- Avoid receiving PHI in the initial release. If future PHI processing is considered, stop for a separate HIPAA/privacy/security architecture review, risk analysis, BAAs where applicable, minimum-necessary controls, encryption, retention/deletion policy, audit logging and incident response.
- Have qualified U.S. healthcare/regulatory counsel review final marketing language and trademark presentation before public launch. This specification is product risk control, not a legal opinion.

## 6. Data and update architecture
- Store source records with issuer, source URL, document/file identifier, version/revision, publication date, effective date, retrieved timestamp, checksum and supersession status.
- Keep raw source snapshots and normalized rule records separately.
- Do not publish a rule update automatically until validation checks pass; conflicting or failed updates move to a review queue.
- Show stale-source warnings and fail closed to **Not evaluated** when authoritative data is missing.
- Maintain a rule audit trail: source changed, parser version, rule changed, reviewer, approval time and effective date.
- Separate national CMS rules, DME MAC jurisdictional policies, state Medicaid policies and commercial payer policies.

## 7. Delivery phases
**Phase 1 — safe MVP**
- HCPCS lookup from official CMS quarterly source.
- Date-of-service-aware code status.
- CMS DMEPOS fee-schedule context.
- PA and F2F/WOPD checks.
- Source citations and transparent result states.
- Initial Brightree and NikoHealth workflow guides; DMEWorks!/Bonafide follow after source validation.
- No PHI, no external account connection, no automated claim submission.

**Phase 2**
- LCD/article matching and product-specific documentation checklists.
- DME MAC jurisdiction and payer-specific rules with version control.
- De-identified CSV field mapping/import and printable pre-bill report.
- CPR+ and other platform guides after vendor-source validation.

**Phase 3 — only with authorization**
- Official API/partner integrations, starting with a documented vendor-approved route.
- Account-level audit history and role controls.
- Any PHI capability only after separate legal, HIPAA and security approval.

## 8. Acceptance criteria
- No result can be called “pass” if required source data is missing or stale.
- Every positive requirement and every warning links to its authority and effective date.
- Date of service controls which HCPCS and policy version is evaluated.
- PA and F2F/WOPD are independently evaluated; one must not be inferred from the other.
- Payer and jurisdiction context are explicit; Medicare policy is never silently applied to commercial/Medicaid plans.
- Platform guidance contains no unverified menu paths or claims of integration.
- No PHI fields or patient-level uploads in Phase 1.
- Responsive, accessible UI consistent with DMEvia's current warm theme and shared navigation/footer.
- Existing account, Paddle, directory and Rule Radar flows remain unchanged.
