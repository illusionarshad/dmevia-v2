-- Reconstructed Course 1 and Course 2 curriculum seed.
-- Idempotent: natural-key conflicts are left unchanged.
-- This migration creates draft content only. Publication requires the separate
-- automated QA run and publication-gate workflow.
begin;
insert into public.learning_courses(course_code,slug,title,description,level,estimated_minutes,status,version,jurisdiction)
values
('C1','dmepos-foundations','DMEPOS Foundations','Foundational education on DMEPOS benefit categories, Medicare program structure, coding basics, supplier roles and operational lifecycle.','beginner',180,'draft',1,'US - Original Medicare Part B DMEPOS'),
('C2','medicare-coverage-documentation','Medicare Coverage and Documentation','Operational application of Medicare DMEPOS coverage rules, practitioner orders, clinical documentation, delivery evidence, refills and audit readiness.','intermediate',210,'draft',1,'US - Original Medicare Part B DMEPOS')
on conflict(course_code) do nothing;
insert into public.learning_lessons(course_id,lesson_code,slug,title,summary,sequence_no,estimated_minutes,content_markdown,status,version,jurisdiction,regulatory_review_status,next_review_due)
select c.id,'C1-L01','introduction','Introduction to DMEPOS and the Supplier Ecosystem','Reconstructed manuscript; draft pending source verification and automated QA.',1,30,'# C1-L01 — Introduction to DMEPOS and the Supplier Ecosystem

## Objectives
Define DMEPOS; distinguish its four broad item groups; identify principal stakeholders; and explain why an item category alone does not establish Medicare coverage.

## 1. What DMEPOS means
DMEPOS refers to durable medical equipment, prosthetics, orthotics and supplies. These are not interchangeable categories. Durable medical equipment (DME) generally describes equipment that can withstand repeated use, serves a medical purpose, is generally not useful to a person without an illness or injury, and is appropriate for use in the home under Medicare''s statutory definition. Prosthetic devices replace all or part of an internal body organ or function. Orthotic devices support, align, prevent or correct deformities or improve function of a movable body part. Supplies are consumable items used in connection with covered medical treatment or equipment; coverage depends on the applicable benefit and policy.

## 2. The supplier''s role
A DMEPOS supplier may receive a referral, verify beneficiary and payer information, confirm product and coverage requirements, obtain required orders and records, furnish the item, document delivery, submit claims when eligible, and provide required follow-up. Each step must be supported by accurate records. A referral or prescription is not a promise of coverage or payment.

## 3. Stakeholders
CMS administers Medicare policy. DME Medicare Administrative Contractors (DME MACs) process claims and publish jurisdictional guidance. Treating practitioners document clinical need and issue orders. Suppliers furnish items and maintain supplier-standard compliance. Beneficiaries make informed choices and confirm receipt/need where required. Manufacturers provide product specifications and safety information, but manufacturer marketing does not establish Medicare coverage.

## 4. The policy environment
Coverage may depend on statute, regulations, National Coverage Determinations, Local Coverage Determinations, related policy articles, coding instructions and program-integrity guidance. A DME MAC policy applies within its jurisdiction and effective period. Medicare Advantage plans may have different networks and authorization workflows. Staff must identify payer, date of service, item and jurisdiction before applying a rule.

## 5. Practical example
A practitioner orders a hospital bed. The supplier should not assume every hospital bed configuration is covered. Staff identify the exact item and code, verify the beneficiary''s coverage, locate the applicable national/local policy, confirm clinical criteria and required records, and document the outcome before furnishing and billing.

## Knowledge check
1. Does the DMEPOS label guarantee coverage? No.
2. Who administers Medicare policy? CMS.
3. Who processes DMEPOS claims in Original Medicare? The applicable DME MAC.
4. Does manufacturer advertising prove medical necessity? No.
5. Why identify date of service? Rules, codes and policy versions can change.

## Sources
CMS Medicare coverage: https://www.medicare.gov/coverage
CMS DME coverage: https://www.medicare.gov/coverage/durable-medical-equipment-dme-coverage
CMS DME MAC information: https://www.cms.gov/medicare/enrollment-renewal/providers-suppliers/information-centers/dmepos
Social Security Act: https://www.ssa.gov/OP_Home/ssact/title18/1862.htm

---
**Editorial status:** Reconstructed curriculum draft. This manuscript is not a compliance certification and must pass current-source verification and automated content QA before publication.


## DME definition detail
For equipment classified as DME after January 1, 2012, Medicare''s statutory definition includes an expected life of at least three years, in addition to repeated-use capability, primary medical purpose, general lack of usefulness to a person without illness or injury, and suitability for use in the home. This definition is specific to the DME benefit category and should not be substituted for the statutory descriptions of prosthetics, orthotics or supplies.
','draft',1,'US - Original Medicare Part B DMEPOS','pending_human_review','2027-03-20'
from public.learning_courses c where c.course_code='C1'
on conflict(lesson_code) do nothing;
insert into public.learning_lessons(course_id,lesson_code,slug,title,summary,sequence_no,estimated_minutes,content_markdown,status,version,jurisdiction,regulatory_review_status,next_review_due)
select c.id,'C1-L02','medicare-fundamentals','Medicare Fundamentals for DMEPOS Suppliers','Reconstructed manuscript; draft pending source verification and automated QA.',2,30,'# C1-L02 — Medicare Fundamentals for DMEPOS Suppliers

## Objectives
Distinguish Medicare parts; explain Original Medicare Part B''s general relationship to DMEPOS; and identify why eligibility and payer type must be checked for each transaction.

## 1. Medicare at a glance
Medicare is a federal health insurance program primarily for people age 65 or older and certain younger people with qualifying disabilities or conditions. Part A generally covers specified inpatient and facility services. Part B covers eligible outpatient medical services and certain medical equipment and supplies. Part C (Medicare Advantage) is delivered through private Medicare-approved plans and may use plan networks and authorization rules. Part D provides outpatient prescription drug coverage.

## 2. Original Medicare and Part B
Many DMEPOS claims are considered under the Part B medical benefit. General eligibility does not mean a particular item is covered. The item must fit a Medicare benefit category and meet applicable coverage criteria. Deductibles, coinsurance, assignment, supplier participation and other coverage may affect the beneficiary''s financial responsibility.

## 3. Medicare Advantage is not identical
Medicare Advantage plans administer benefits through plan-specific arrangements. A supplier must verify network status, prior authorization, documentation and claim submission rules with the plan. Do not assume that an Original Medicare DME MAC LCD or process fully describes a Medicare Advantage plan''s operational requirements.

## 4. Eligibility and coordination
Before furnishing, verify active coverage for the date of service, Part B status, relevant plan enrollment, other insurance, and any payer-specific requirements using approved eligibility channels. Eligibility checks are point-in-time information, not a guarantee that a claim will be paid. Record the date, source and result of the check.

## 5. Beneficiary communication
Explain estimates and potential cost-sharing carefully. Do not promise payment or tell a beneficiary that an item is free based only on an eligibility response. Where an Advance Beneficiary Notice of Noncoverage (ABN) is appropriate, follow current CMS instructions and timing requirements; an ABN is not a device to waive all supplier obligations.

## Scenario
A beneficiary presents a Medicare card but is enrolled in a Medicare Advantage plan. The supplier must verify the plan, network and authorization rules rather than automatically routing the claim to the Original Medicare DME MAC.

## Knowledge check
1. Which Medicare part commonly covers eligible DMEPOS? Part B.
2. Does Part B enrollment alone prove item coverage? No.
3. Do Medicare Advantage plans always use identical Original Medicare workflows? No.
4. Is an eligibility response a payment guarantee? No.
5. When should payer type be established? Before furnishing and billing.

## Sources
Medicare parts: https://www.medicare.gov/basics/get-started-with-medicare
Medicare coverage: https://www.medicare.gov/coverage
Medicare Advantage: https://www.medicare.gov/health-drug-plans/health-plans
CMS ABN information: https://www.cms.gov/medicare/medicare-general-information/bni/abn

---
**Editorial status:** Reconstructed curriculum draft. This manuscript is not a compliance certification and must pass current-source verification and automated content QA before publication.
','draft',1,'US - Original Medicare Part B DMEPOS','pending_human_review','2027-03-20'
from public.learning_courses c where c.course_code='C1'
on conflict(lesson_code) do nothing;
insert into public.learning_lessons(course_id,lesson_code,slug,title,summary,sequence_no,estimated_minutes,content_markdown,status,version,jurisdiction,regulatory_review_status,next_review_due)
select c.id,'C1-L03','benefit-medical-necessity','DMEPOS Benefit Categories and Medical Necessity','Reconstructed manuscript; draft pending source verification and automated QA.',3,30,'# C1-L03 — DMEPOS Benefit Categories and Medical Necessity

## Objectives
Explain the benefit-category test; distinguish it from reasonable-and-necessary criteria; and locate the policy governing a particular item.

## 1. Two separate questions
A Medicare coverage analysis should not collapse two questions into one. First, does the item fall within a statutory Medicare benefit category? Second, does the item meet the applicable reasonable-and-necessary and policy-specific criteria for this beneficiary and date of service? Failure on either question can result in noncoverage.

## 2. DME definition
The statutory definition of DME includes equipment that can withstand repeated use, has an expected life of at least three years for items classified as DME after January 1, 2012, is primarily and customarily used for a medical purpose, is generally not useful to a person in the absence of illness or injury, and is appropriate for use in the home. Other benefit categories have their own statutory descriptions; do not apply the DME test mechanically to prosthetics, orthotics or supplies.

## 3. Reasonable and necessary
Coverage policies may specify diagnoses, functional limitations, clinical findings, trial periods, equipment features, frequency limits, continued-use evidence and other conditions. The treating record should support the actual item furnished. A diagnosis code, order, supplier note or generic statement of need does not automatically satisfy all policy criteria.

## 4. Policy research workflow
Identify exact item and HCPCS code; date of service; beneficiary location and DME MAC jurisdiction; search the CMS Medicare Coverage Database; review applicable NCD, LCD and associated policy article; check effective and revision dates; read coding and documentation requirements; and retain a dated source record. If no LCD applies, consult national rules and other controlling guidance.

## 5. Policy hierarchy and conflicts
Statutes and regulations establish governing requirements. NCDs establish national coverage determinations. LCDs address local coverage within a contractor''s jurisdiction, consistent with national requirements. Related articles often explain coding and documentation. When guidance appears inconsistent, escalate for compliance review rather than selecting the most permissive excerpt.

## Scenario
A product is marketed as medically beneficial but has no applicable Medicare benefit basis or does not meet the relevant policy criteria. Marketing claims cannot create a Medicare benefit. Staff document the coverage research and explain the outcome accurately.

## Knowledge check
1. What are the two basic coverage questions? Benefit category and reasonable-and-necessary criteria.
2. Does an order alone prove coverage? No.
3. Where are NCDs and LCDs searchable? CMS Medicare Coverage Database.
4. Are LCDs universal across all DME MAC jurisdictions? No.
5. What should staff do with an apparent policy conflict? Escalate and document; do not guess.

## Sources
Social Security Act §1861: https://www.ssa.gov/OP_Home/ssact/title18/1861.htm
CMS Medicare Coverage Database: https://www.cms.gov/medicare-coverage-database/
CMS DME coverage: https://www.medicare.gov/coverage/durable-medical-equipment-dme-coverage

---
**Editorial status:** Reconstructed curriculum draft. This manuscript is not a compliance certification and must pass current-source verification and automated content QA before publication.


## DME statutory definition detail
For equipment classified as DME after January 1, 2012, the statutory definition includes an expected life of at least three years. It also requires that the equipment can withstand repeated use, is primarily and customarily used for a medical purpose, is generally not useful to a person without illness or injury, and is appropriate for use in the home. These criteria describe the DME benefit category; they do not replace item-specific reasonable-and-necessary coverage criteria.
','draft',1,'US - Original Medicare Part B DMEPOS','pending_human_review','2027-03-20'
from public.learning_courses c where c.course_code='C1'
on conflict(lesson_code) do nothing;
insert into public.learning_lessons(course_id,lesson_code,slug,title,summary,sequence_no,estimated_minutes,content_markdown,status,version,jurisdiction,regulatory_review_status,next_review_due)
select c.id,'C1-L04','hcpcs-basics','HCPCS Coding and Product Classification Basics','Reconstructed manuscript; draft pending source verification and automated QA.',4,30,'# C1-L04 — HCPCS Coding and Product Classification Basics

## Objectives
Describe HCPCS levels; explain code descriptors, modifiers and units; and apply a safe code-verification workflow.

## 1. HCPCS structure
The Healthcare Common Procedure Coding System supports standardized reporting of healthcare items and services. Level I consists of CPT codes maintained by the American Medical Association. Level II codes are alphanumeric and are used for many products, supplies and services not represented by CPT, including many DMEPOS items. A code descriptor is a classification, not a coverage decision.

## 2. Select the correct code
Code selection should reflect the item actually furnished, its features, intended use and applicable coding instructions. Compare the manufacturer''s specifications with the official descriptor and any applicable DME MAC coding article. Do not select a code solely because it has a higher reimbursement amount or because it appears on an old invoice.

## 3. Modifiers and units
Modifiers add information about an item or claim circumstance. Units represent the quantity or billing measure defined by the code and policy. The same product family may have distinct codes, modifiers or unit rules. Incorrect modifiers or units can cause rejection, incorrect payment or compliance exposure.

## 4. Annual and quarterly updates
HCPCS files and related payment/coding policies are updated. A code can be added, revised, deleted or assigned new instructions. Verify the code set effective for the date of service and retain evidence of the version used. Do not assume a code remains valid because it appeared on a prior claim.

## 5. Practical control
Maintain a coding reference workflow: identify product; capture model/specifications; search the current CMS HCPCS file; review DME MAC policy article and fee schedule where relevant; verify modifiers and units; document rationale; and have unusual or ambiguous cases reviewed by qualified coding/compliance staff.

## Scenario
A product is similar to an item previously billed but has a different feature that affects classification. Staff must review the current descriptor and coding guidance rather than copying the previous claim.

## Knowledge check
1. Which HCPCS level commonly identifies DMEPOS products? Level II.
2. Does a code prove coverage? No.
3. What do modifiers do? Add claim-specific information.
4. What must units reflect? The code''s defined billing measure and policy.
5. Which code-set version applies? The version effective for the date of service.

## Sources
CMS HCPCS: https://www.cms.gov/medicare/coding-billing/healthcare-common-procedure-system
CMS DME MAC resources: https://www.cms.gov/medicare/enrollment-renewal/providers-suppliers/information-centers/dmepos

---
**Editorial status:** Reconstructed curriculum draft. This manuscript is not a compliance certification and must pass current-source verification and automated content QA before publication.


## Operational application and common coding risks
A defensible coding decision is traceable from the physical item to the code descriptor. Keep a product file containing manufacturer, model, relevant specifications, accessories included, and the source used to support classification. If a product changes, re-evaluate whether the existing code remains appropriate. Distinguish a replacement part from a complete item, and distinguish an accessory from a separately billable product according to current instructions. When a code is not clearly supported, pause billing and request coding review rather than choosing a code by reimbursement value. A coding reference should identify the file version and the date it was checked. This creates a repeatable audit trail and helps prevent staff from carrying forward a code after the underlying product or policy has changed.
','draft',1,'US - Original Medicare Part B DMEPOS','pending_human_review','2027-03-20'
from public.learning_courses c where c.course_code='C1'
on conflict(lesson_code) do nothing;
insert into public.learning_lessons(course_id,lesson_code,slug,title,summary,sequence_no,estimated_minutes,content_markdown,status,version,jurisdiction,regulatory_review_status,next_review_due)
select c.id,'C1-L05','service-lifecycle','The DMEPOS Service and Documentation Lifecycle','Reconstructed manuscript; draft pending source verification and automated QA.',5,30,'# C1-L05 — The DMEPOS Service and Documentation Lifecycle

## Objectives
Map the supplier workflow; identify controls at each stage; and explain why contemporaneous records matter.

## 1. Intake and referral
Capture beneficiary identity, contact details, referral source, requested item, treating practitioner and relevant clinical context using approved systems. Confirm consent and privacy safeguards. A referral is a starting point, not a coverage determination.

## 2. Eligibility and coverage research
Verify payer and date-specific eligibility. Identify the exact item and code, applicable policy and jurisdiction, documentation requirements, prior authorization, and any face-to-face/WOPD rule. Record the source version and research date.

## 3. Order and record collection
Obtain a valid order and supporting medical records required by the applicable policy. Check completeness, dates, practitioner identity/signature, item description and consistency. Resolve gaps before furnishing when the rule requires pre-delivery documentation.

## 4. Fulfilment and delivery
Ensure the item supplied matches the order and coverage documentation. Follow applicable supplier standards, product safety instructions, delivery requirements and beneficiary education. Record delivery using a compliant proof-of-delivery method.

## 5. Claim and follow-up
Validate code, modifiers, units, dates, payer and supporting records before submission. Monitor claim status and remittance. Handle requests for additional documentation within deadlines. Maintain records for required periods and respond truthfully to audits.

## 6. Separation of duties and escalation
A sales or intake target must never override coverage requirements. Escalate conflicting records, questionable orders, suspected identity issues, product substitutions and requests to alter records. Never backdate or fabricate documentation.

## Scenario
The requested model is unavailable and staff propose a substitute. Confirm whether the substitution changes coding, coverage, order requirements or beneficiary consent before furnishing; document the actual item delivered.

## Knowledge check
1. Is a referral enough to establish coverage? No.
2. When should coverage requirements be identified? Before furnishing.
3. What must delivery evidence identify? The actual item and delivery event in accordance with policy.
4. May a supplier backdate an order? No.
5. What happens when a substitute item changes the billed item? Reassess code, policy and order requirements.

## Sources
CMS DMEPOS General Documentation Requirements: https://www.cms.gov/training-education/medicare-learning-networkr-mln/compliance/medicare-provider-compliance-tips/dmepos-general-documentation-requirements
42 CFR 424.57: https://www.ecfr.gov/current/title-42/chapter-IV/subchapter-B/part-424/section-424.57
CMS Program Integrity Manual: https://www.cms.gov/Regulations-and-Guidance/Guidance/Manuals/downloads/pim83c05.pdf

---
**Editorial status:** Reconstructed curriculum draft. This manuscript is not a compliance certification and must pass current-source verification and automated content QA before publication.


## Control points across the lifecycle
Each stage should have an accountable owner and a recorded outcome. Intake confirms identity and captures the request without promising coverage. Eligibility and coverage research establish payer route, item-specific policy and required pre-delivery conditions. Documentation review checks that the record actually supports the item. Fulfilment confirms that the item delivered matches the order and approved workflow. Billing validates the code, units and supporting documents. Follow-up tracks equipment issues, refills, continued need/use where applicable and payer requests. A workflow status such as “complete” should be based on evidence, not a verbal assurance. When a required document is missing, the record should show the gap, the person responsible for resolution and whether delivery or billing is on hold.
','draft',1,'US - Original Medicare Part B DMEPOS','pending_human_review','2027-03-20'
from public.learning_courses c where c.course_code='C1'
on conflict(lesson_code) do nothing;
insert into public.learning_lessons(course_id,lesson_code,slug,title,summary,sequence_no,estimated_minutes,content_markdown,status,version,jurisdiction,regulatory_review_status,next_review_due)
select c.id,'C1-L06','beneficiary-operations','Beneficiary Communication and Supplier Operations','Reconstructed manuscript; draft pending source verification and automated QA.',6,30,'# C1-L06 — Beneficiary Communication and Supplier Operations

## Objectives
Communicate coverage and cost uncertainty accurately; protect beneficiary information; and route complaints and operational issues appropriately.

## 1. Clear, non-misleading communication
Explain what is known, what remains subject to payer review, estimated cost-sharing and any required authorization. Avoid guarantees such as “Medicare will pay” unless the payer has issued a binding determination applicable to the facts. Distinguish a supplier estimate from an adjudicated claim.

## 2. Beneficiary rights and service
Treat beneficiaries respectfully, provide understandable product and service information, respond to questions and complaints, and avoid pressure to accept unnecessary or unsuitable equipment. Follow applicable Medicare supplier standards and consumer-protection requirements.

## 3. Privacy and minimum necessary
Use only approved systems and role-based access. Share protected health information only as permitted and needed for the task. Verify identity before disclosure, secure devices and records, and report suspected privacy incidents promptly through the organization''s process.

## 4. Complaints and escalation
Log complaint date, issue, product, parties involved, actions taken and resolution. Escalate safety complaints, suspected fraud, coercion, privacy events, product defects and repeated service failures. Do not erase unfavorable feedback or retaliate against a complainant.

## 5. Operational handoffs
A complete handoff includes beneficiary and payer context, item supplied/requested, order and documentation status, authorization status, delivery details, open issues and follow-up owner. Limit sensitive details to what the receiving role needs.

## Scenario
A beneficiary is told that an item is fully covered before the supplier has reviewed the LCD. Correct the communication promptly, document the correction, explain that coverage is not yet confirmed and complete the required research.

## Knowledge check
1. Should staff promise payment before adjudication? No.
2. What is the minimum-necessary principle? Limit PHI access/disclosure to what is needed and permitted.
3. Should complaints be deleted after resolution? No; retain according to policy.
4. What should be escalated immediately? Safety, fraud, privacy and coercion concerns.
5. What makes a good handoff? Accurate status, open actions and accountable ownership.

## Sources
42 CFR 424.57: https://www.ecfr.gov/current/title-42/chapter-IV/subchapter-B/part-424/section-424.57
HHS HIPAA for Professionals: https://www.hhs.gov/hipaa/for-professionals/index.html
CMS Medicare Supplier Standards: https://www.cms.gov/medicare/enrollment-renewal/providers-suppliers/durable-medical-equipment-prosthetics-orthotics-supplies-dmepos

---
**Editorial status:** Reconstructed curriculum draft. This manuscript is not a compliance certification and must pass current-source verification and automated content QA before publication.


## Communication examples and escalation
Use conditional language when coverage is not confirmed: “We are checking the applicable Medicare policy and documentation requirements; payment depends on the payer''s review of the complete claim.” If an estimate changes, explain the reason and update the beneficiary before proceeding where practicable. For a complaint, record the beneficiary''s own description, the date received, the product or service involved, the response provided and the follow-up owner. For suspected product harm, stop the affected workflow as appropriate and notify the designated safety/compliance contact. For a suspected privacy incident, preserve relevant facts and report through the incident process promptly; staff should not investigate by accessing unrelated records. Respectful communication includes explaining alternatives and avoiding pressure or misleading statements.
','draft',1,'US - Original Medicare Part B DMEPOS','pending_human_review','2027-03-20'
from public.learning_courses c where c.course_code='C1'
on conflict(lesson_code) do nothing;
insert into public.learning_lessons(course_id,lesson_code,slug,title,summary,sequence_no,estimated_minutes,content_markdown,status,version,jurisdiction,regulatory_review_status,next_review_due)
select c.id,'C2-L01','policy-research','Medicare Coverage Rules and Policy Research','Reconstructed manuscript; draft pending source verification and automated QA.',1,30,'# C2-L01 — Medicare Coverage Rules and Policy Research

## Objectives
Locate controlling coverage guidance, identify jurisdiction and effective date, and preserve a reproducible research record.

## 1. Coverage is item- and date-specific
Start with beneficiary payer, item description, HCPCS code, date of service and place of residence. Identify the DME MAC jurisdiction for Original Medicare. Medicare Advantage plan rules require separate plan verification.

## 2. Sources and their roles
Statutes and regulations establish legal requirements. National Coverage Determinations address national Medicare coverage. Local Coverage Determinations address coverage within a contractor''s jurisdiction. Associated policy articles frequently explain coding, documentation and operational details. CMS manuals and MLN education provide program instructions and explanations. A supplier''s internal checklist cannot override official policy.

## 3. Research method
Search the CMS Medicare Coverage Database using code, keyword and policy number. Open the LCD and associated article. Confirm status, effective date, revision history, jurisdiction and date-of-service applicability. Read coverage indications, limitations, documentation requirements, coding guidance and related references. Search for applicable NCDs and national instructions. Save the official URL, title, version/date, checked timestamp and a concise relevance note.

## 4. Interpreting policy carefully
Do not read only the coverage paragraph. Requirements may appear in limitations, documentation, coding or related articles. Distinguish initial coverage from continued use, replacement, repair and refill rules. If no LCD is found, absence of an LCD does not mean automatic coverage; review statutory and national rules and other applicable requirements.

## 5. Changes and uncertainty
A policy can be proposed, revised, retired or superseded. Check the version effective on the date of service, not simply the latest page today. Escalate ambiguity or apparent conflict. Do not use search snippets as the sole authority.

## Scenario
A policy article was updated after the date of service. Staff must determine which version governed the service date and retain that historical version or evidence, rather than applying today''s rule retroactively.

## Knowledge check
1. Which database contains NCDs and LCDs? CMS Medicare Coverage Database.
2. Do LCDs apply identically nationwide? No.
3. What date determines applicable policy version? The relevant date of service and policy effective period.
4. Does no LCD mean guaranteed coverage? No.
5. What should a research record contain? Source identity, URL, version/effective date, jurisdiction, checked date and relevance.

## Sources
CMS Medicare Coverage Database: https://www.cms.gov/medicare-coverage-database/
CMS DME MAC resources: https://www.cms.gov/medicare/enrollment-renewal/providers-suppliers/information-centers/dmepos
Medicare Program Integrity Manual: https://www.cms.gov/Regulations-and-Guidance/Guidance/Manuals/downloads/pim83c05.pdf

---
**Editorial status:** Reconstructed curriculum draft. This manuscript is not a compliance certification and must pass current-source verification and automated content QA before publication.


## Research record example
For each item, create a compact evidence record: payer and jurisdiction; date of service; item description and HCPCS code; policy number and title; status and effective date; related article; specific criteria checked; source URL; and the date the reviewer accessed it. If a policy has been revised, preserve the version that applied to the service date and note whether a later version changes the analysis. Search results and snippets are discovery aids only. Open the primary source and inspect the complete relevant sections, including limitations, documentation and coding. If an item appears on a CMS Master List, determine separately whether it is also on a Required List; presence on the Master List alone does not automatically impose prior authorization or WOPD. Escalate uncertainty and retain the reason for the decision.
','draft',1,'US - Original Medicare Part B DMEPOS','pending_human_review','2027-03-20'
from public.learning_courses c where c.course_code='C2'
on conflict(lesson_code) do nothing;
insert into public.learning_lessons(course_id,lesson_code,slug,title,summary,sequence_no,estimated_minutes,content_markdown,status,version,jurisdiction,regulatory_review_status,next_review_due)
select c.id,'C2-L02','medical-necessity','Medical Necessity and Clinical Documentation','Reconstructed manuscript; draft pending source verification and automated QA.',2,30,'# C2-L02 — Medical Necessity and Clinical Documentation

## Objectives
Identify the clinical record evidence relevant to coverage; distinguish contemporaneous practitioner records from supplier-generated summaries; and recognize insufficient or contradictory documentation.

## 1. The medical record is the evidence
The treating practitioner''s medical record should establish the beneficiary''s condition, functional limitations, relevant findings, treatment plan and why the specific item is reasonable and necessary under the applicable policy. Required elements vary by item and policy. A diagnosis alone may not establish the required severity, duration, functional status or failed alternatives.

## 2. Beneficiary-specific and contemporaneous
Evidence should relate to the beneficiary and the service period. Records should be created by the responsible professional in the ordinary course of care. Supplier intake notes can record information but cannot replace clinical findings that must be documented by the treating practitioner.

## 3. Match the record to the item
Compare the requested product, features and quantity with the clinical rationale and policy criteria. If the record supports a standard item but the order requests a more complex configuration, identify the missing rationale. Do not infer clinical facts or add findings to a practitioner''s record.

## 4. Resolve gaps before furnishing
Use a compliant process to request clarification or additional records. Preserve the original record and any subsequent addendum with its actual date and author. Never coach a practitioner to copy boilerplate that does not reflect the encounter or beneficiary.

## 5. Continued need and use
Some policies require evidence of continued medical need, use or benefit for ongoing rental or replacement situations. Apply the exact policy and timing; do not assume every item has identical requirements.

## Scenario
The order requests a power mobility device, but the available record describes only general mobility difficulty and omits policy-required functional findings. The supplier should identify the gap and request appropriate clinical documentation before proceeding, rather than assuming the diagnosis is enough.

## Knowledge check
1. Is a diagnosis code always sufficient? No.
2. Can supplier notes replace required practitioner findings? No.
3. What if documentation conflicts with the requested item? Resolve the discrepancy before proceeding.
4. May staff create a clinical addendum for a practitioner? No.
5. Where are item-specific criteria found? Applicable NCD/LCD and related policy article.

## Sources
CMS DMEPOS General Documentation Requirements: https://www.cms.gov/training-education/medicare-learning-networkr-mln/compliance/medicare-provider-compliance-tips/dmepos-general-documentation-requirements
CMS Medicare Coverage Database: https://www.cms.gov/medicare-coverage-database/
CMS Program Integrity Manual, Chapter 5: https://www.cms.gov/Regulations-and-Guidance/Guidance/Manuals/downloads/pim83c05.pdf

---
**Editorial status:** Reconstructed curriculum draft. This manuscript is not a compliance certification and must pass current-source verification and automated content QA before publication.


## Practical documentation review sequence
Read the record in context rather than searching only for a diagnosis or keyword. Confirm the encounter date and author; identify the condition and functional limitation; locate the findings required by the applicable policy; connect those findings to the requested item and its features; and check whether the record supports quantity, duration and continued use where relevant. Compare the record with the SWO and the actual item furnished. A discrepancy should be documented and resolved through an authorized clarification process. Do not copy a prior beneficiary''s clinical narrative or use boilerplate as a substitute for individualized evidence. If the practitioner supplies a legitimate late entry, retain its true creation date and author and follow the applicable professional and payer rules. The supplier should not edit the practitioner''s medical record.
','draft',1,'US - Original Medicare Part B DMEPOS','pending_human_review','2027-03-20'
from public.learning_courses c where c.course_code='C2'
on conflict(lesson_code) do nothing;
insert into public.learning_lessons(course_id,lesson_code,slug,title,summary,sequence_no,estimated_minutes,content_markdown,status,version,jurisdiction,regulatory_review_status,next_review_due)
select c.id,'C2-L03','swo-orders','Standard Written Orders and Practitioner Requirements','Reconstructed manuscript; draft pending source verification and automated QA.',3,30,'# C2-L03 — Standard Written Orders and Practitioner Requirements

## Objectives
Identify the required SWO elements; distinguish order timing from WOPD; and recognize when a new or revised order is needed.

## 1. Standard Written Order
For Medicare-billed DMEPOS, a written order/prescription from the treating practitioner is generally required. The SWO includes beneficiary name or MBI; order date; general description of the item; quantity when applicable; treating practitioner''s name or NPI; and treating practitioner''s signature. The description may use a narrative, HCPCS code, HCPCS narrative or brand/model, subject to current CMS instructions.

## 2. Timing
The SWO must be communicated to the supplier before claim submission. For items on the Required Face-to-Face Encounter and Written Order Prior to Delivery list, the completed order must be communicated before delivery. Do not confuse the general SWO timing rule with the stricter WOPD timing requirement.

## 3. Practitioner and signature checks
Verify that the ordering practitioner is eligible to order the item under applicable rules and that the signature is valid under CMS signature requirements. A stamped signature is generally not acceptable except where CMS rules permit; follow current official signature guidance. Do not accept a supplier-created or beneficiary-signed substitute for the practitioner''s required order.

## 4. Changes and new orders
A new order may be required for initial purchases and rentals, changes in the order, replacement, and other defined circumstances. Specific rules can differ by item and policy. Verify the current CMS/DME MAC guidance for the event rather than relying on a generic rule.

## 5. Record integrity
Retain the order as received, including transmission evidence where relevant. Corrections and addenda must preserve the true author, date and content. Never backdate, alter a signature or represent a draft as a completed order.

## Scenario
The supplier receives an unsigned order before delivery. Staff cannot treat it as a valid signed SWO. Obtain a compliant order and, if the item is subject to WOPD, ensure all timing requirements are satisfied before delivery.

## Knowledge check
1. Name six SWO elements. Beneficiary, date, item description, quantity if applicable, practitioner name/NPI, signature.
2. General SWO communication deadline? Before claim submission.
3. WOPD item deadline? Before delivery.
4. Can a supplier sign for the practitioner? No.
5. Can an order be backdated? No.

## Sources
CMS DMEPOS Order Requirements: https://www.cms.gov/data-research/monitoring-programs/medicare-fee-service-compliance-programs/medical-review-and-education/dmepos-order-requirements
DME MAC Standard Documentation Requirements (A55426): https://www.cms.gov/medicare-coverage-database/view/article.aspx?articleid=55426
CMS Program Integrity Manual: https://www.cms.gov/Regulations-and-Guidance/Guidance/Manuals/downloads/pim83c05.pdf

---
**Editorial status:** Reconstructed curriculum draft. This manuscript is not a compliance certification and must pass current-source verification and automated content QA before publication.


## SWO quality-control checklist
Before accepting an order, confirm that the beneficiary identifier matches the claim; the order date is present; the item description is sufficiently specific under CMS instructions; quantity is present when applicable; the treating practitioner''s name or NPI is recorded; and the practitioner''s signature is present and valid. Check that the order corresponds to the item actually furnished and that any change or replacement has been handled under the applicable rule. Retain the received order and available transmission evidence. A supplier may request correction or clarification, but must not create missing clinical content, alter the practitioner''s signature or change the order date. For items on the Required List, separately check that the completed order was received before delivery. Record the outcome of each check so another reviewer can reproduce it.


## Required order versus supporting evidence
CMS guidance states that Medicare-billed DMEPOS claims require a written order or prescription from the treating practitioner as a condition for payment. The SWO is one component of the file; it does not replace medical-record support, correct coding or proof of delivery. Confirm the six standardized order elements and separately check whether the item is subject to WOPD. The order''s existence does not establish that the clinical record supports the requested item or that other payment conditions have been met.
','draft',1,'US - Original Medicare Part B DMEPOS','pending_human_review','2027-03-20'
from public.learning_courses c where c.course_code='C2'
on conflict(lesson_code) do nothing;
insert into public.learning_lessons(course_id,lesson_code,slug,title,summary,sequence_no,estimated_minutes,content_markdown,status,version,jurisdiction,regulatory_review_status,next_review_due)
select c.id,'C2-L04','face-to-face-wopd','Face-to-Face Encounters and Written Order Prior to Delivery','Reconstructed manuscript; draft pending source verification and automated QA.',4,30,'# C2-L04 — Face-to-Face Encounters and Written Order Prior to Delivery

## Objectives
Apply the Required List; distinguish encounter, order and prior authorization requirements; and verify timing for the date of service.

## 1. Required List
CMS maintains a list of specified items subject to face-to-face encounter and written order prior to delivery requirements. The list can change. Confirm that the exact item/code is on the list applicable to the date of service. Never rely solely on a static spreadsheet or an old training slide.

## 2. Face-to-face encounter
For a listed item, the required face-to-face encounter must occur within the applicable six-month period before the order. The encounter must be conducted by a qualifying practitioner and address the medical condition that supports the item. The medical record must contain the required clinical documentation. Check the current CMS requirements for practitioner qualifications and any item-specific details.

## 3. Written Order Prior to Delivery
For a listed item, the completed written order must be communicated to the supplier before delivery. The supplier must also satisfy applicable general SWO requirements. The exact relationship between encounter, order preparation and delivery must be checked against current CMS instructions for the item. Do not assume that obtaining an order after delivery can cure a missed WOPD deadline.

## 4. Separate prior authorization
Prior authorization is a separate program that applies to selected items and codes. It is not interchangeable with face-to-face/WOPD. An item may be subject to one, both or neither depending on current CMS programs and dates. Verify each requirement independently.

## 5. Operational controls
Maintain a current Required List source, code mapping and effective-date check. At intake, identify the item; verify whether listed; validate encounter date and documentation; confirm order completion and receipt before delivery; and separately verify prior authorization. Hold delivery when a required pre-delivery condition is unmet.

## Scenario
A listed item has a signed order but no qualifying encounter within the required period. The supplier must not treat the order alone as satisfying the face-to-face requirement. Obtain compliant documentation and assess whether delivery can lawfully proceed.

## Knowledge check
1. Is the Required List static forever? No.
2. What is the general encounter lookback? Within six months before the order.
3. When must WOPD reach the supplier? Before delivery.
4. Is prior authorization the same as WOPD? No.
5. What should staff do if a pre-delivery condition is missing? Hold delivery and resolve it.

## Sources
CMS DMEPOS Order Requirements: https://www.cms.gov/data-research/monitoring-programs/medicare-fee-service-compliance-programs/medical-review-and-education/dmepos-order-requirements
CMS DMEPOS Prior Authorization: https://www.cms.gov/data-research/monitoring-programs/medicare-fee-service-compliance-programs/prior-authorization-and-pre-claim-review-initiatives/prior-authorization-process-certain-durable-medical-equipment-prosthetics-orthotics-and-supplies
CMS Medicare Coverage Database: https://www.cms.gov/medicare-coverage-database/

---
**Editorial status:** Reconstructed curriculum draft. This manuscript is not a compliance certification and must pass current-source verification and automated content QA before publication.


## Distinguishing the CMS lists
CMS maintains a Master List of DMEPOS items that may be subject to additional conditions. Presence on the Master List does not, by itself, mean that every item requires prior authorization or a face-to-face encounter. CMS separately identifies the Required Prior Authorization List and the Required Face-to-Face Encounter and Written Order Prior to Delivery List. These lists can differ and may be updated on different timelines. As of October 28, 2026, CMS reported 550 items on the Master List, 82 on the Required Prior Authorization List and 105 on the face-to-face/WOPD list. These counts are time-sensitive; consult the current CMS page and the list applicable to the date of service. Confirm each program independently and retain the source version used.


## 2026 program update: probationary prior authorization
Effective October 15, 2026, CMS began a one-year probationary prior authorization process for certain DMEPOS items furnished by newly enrolled suppliers and suppliers undergoing specified changes of ownership. This is an additional program overlay and is distinct from the general Required Prior Authorization List and the face-to-face/WOPD list. A supplier subject to the probationary process must check the applicable list and obtain prior authorization before delivery of designated items. Verify supplier enrollment or ownership-change dates, the item list and the date-of-service rules directly with CMS. Do not assume that a prior authorization exemption under one program removes every other applicable requirement.
','draft',1,'US - Original Medicare Part B DMEPOS','pending_human_review','2027-03-20'
from public.learning_courses c where c.course_code='C2'
on conflict(lesson_code) do nothing;
insert into public.learning_lessons(course_id,lesson_code,slug,title,summary,sequence_no,estimated_minutes,content_markdown,status,version,jurisdiction,regulatory_review_status,next_review_due)
select c.id,'C2-L05','pod-refills-retention','Proof of Delivery, Refills and Record Retention','Reconstructed manuscript; draft pending source verification and automated QA.',5,30,'# C2-L05 — Proof of Delivery, Refills and Record Retention

## Objectives
Identify compliant POD principles; apply refill contact and delivery windows; and preserve records for audit.

## 1. Proof of delivery
Suppliers must maintain proof that the item was delivered to the beneficiary or authorized designee in accordance with applicable CMS/DME MAC requirements. POD should accurately identify the beneficiary, item, quantity, delivery date and recipient/receipt details required by the permitted delivery method. The record must reflect what actually occurred.

## 2. Delivery methods
CMS/DME MAC guidance describes acceptable delivery methods and required evidence for direct delivery, shipping and pickup. Follow the current policy article and retain carrier tracking or signed receipt where applicable. A shipping label alone may not prove delivery to the beneficiary. Confirm that the method and evidence satisfy the rule for the item and circumstance.

## 3. Retention
DMEPOS suppliers generally must retain POD for seven years from the date of service and provide it to the DME MAC upon request. Other records may have different retention requirements under Medicare, privacy, state law or payer contracts; apply the longest applicable requirement and organizational policy.

## 4. Refill confirmation
For refillable supplies, suppliers must contact the beneficiary or representative and obtain affirmative confirmation of need within 30 calendar days of the expected end of the current supply. Do not rely on automatic shipment, standing schedules or blanket prior consent. For shipped refills, document beneficiary name, contact date, item requested and affirmative response before dispensing. Do not deliver earlier than 10 calendar days before the current supply is expected to run out.

## 5. Continued need/use
Some items and rental periods require evidence of continued medical need or use. Verify the applicable policy. Do not assume a refill confirmation replaces clinical documentation or that a delivery record proves continued medical necessity.

## Scenario
A refill is scheduled automatically and shipped without contacting the beneficiary. The supplier has not documented the required affirmative confirmation. The workflow must be corrected; a prior blanket authorization does not substitute for the required contact.

## Knowledge check
1. What does POD prove? Actual delivery as required by policy.
2. General POD retention period? Seven years from date of service.
3. When must refill need be confirmed? Within 30 calendar days of expected end of current supply.
4. Earliest delivery for shipped refill? No earlier than 10 calendar days before supply is expected to run out.
5. Is automatic shipment sufficient? No.

## Sources
CMS DMEPOS Refill Requirements: https://www.cms.gov/dmepos-refill-requirements
DME MAC Standard Documentation Requirements (A55426): https://www.cms.gov/medicare-coverage-database/view/article.aspx?articleid=55426
CMS Medicare Claims Processing Manual, Chapter 20: https://www.cms.gov/regulations-and-guidance/guidance/manuals/downloads/clm104c20.pdf

---
**Editorial status:** Reconstructed curriculum draft. This manuscript is not a compliance certification and must pass current-source verification and automated content QA before publication.


## Complete refill record for shipped items
For shipped refills, the current CMS guidance identifies the beneficiary''s name, date of contact, item requested, affirmative confirmation, and an explanation of the need for the refill as documentation elements to capture before dispensing. The contact must be individualized to the beneficiary or representative. Automated text or email may be used if the captured evidence contains the required information and is available upon request. For an in-person retail pickup, CMS identifies a signed delivery slip or itemized sales receipt as sufficient evidence of the refill request. Do not use a retrospective attestation to replace the required contemporaneous contact.
','draft',1,'US - Original Medicare Part B DMEPOS','pending_human_review','2027-03-20'
from public.learning_courses c where c.course_code='C2'
on conflict(lesson_code) do nothing;
insert into public.learning_lessons(course_id,lesson_code,slug,title,summary,sequence_no,estimated_minutes,content_markdown,status,version,jurisdiction,regulatory_review_status,next_review_due)
select c.id,'C2-L06','audits-adr','Documentation Audits, ADRs and Corrective Action','Reconstructed manuscript; draft pending source verification and automated QA.',6,30,'# C2-L06 — Documentation Audits, ADRs and Corrective Action

## Objectives
Prepare an audit-ready file; respond accurately to additional documentation requests; and correct systemic documentation weaknesses.

## 1. Pre-bill review
A pre-bill checklist should compare beneficiary and payer eligibility; item and code; applicable coverage policy; clinical record; SWO; face-to-face/WOPD where required; prior authorization where applicable; modifiers and units; delivery evidence; and any continued need/use documentation. A checklist supports review but cannot replace the underlying records.

## 2. Additional Documentation Requests
When a DME MAC or other authorized reviewer requests records, identify the claim, request date, scope, deadline and submission method. Assemble the original records relevant to the date of service. Confirm legibility and completeness, retain a copy of the submission and proof of timely delivery, and track the outcome.

## 3. Integrity and prohibited practices
Never fabricate, backdate, alter or selectively omit records to influence review. Do not ask a practitioner to attest to an encounter that did not occur. Clearly label legitimate late entries or addenda with actual author and date, following applicable professional and CMS rules. Preserve audit trails.

## 4. Denial analysis and appeals
Read the remittance and denial reason; distinguish eligibility, coding, medical necessity, missing documentation and timely filing issues. Compare the reason with the record and applicable policy. Appeal only when there is a factual and policy-supported basis; submit relevant evidence within the applicable deadline. Do not submit irrelevant bulk records as a substitute for a reasoned response.

## 5. Corrective action
Trend denials and audit findings by item, code, location, practitioner, intake channel and root cause. Correct workflow, training, templates or system controls. Assign owners and due dates; test whether changes reduce recurrence. Escalate suspected fraud, waste, abuse or deliberate falsification through designated channels.

## Scenario
An ADR requests a practitioner record, but the file contains only the supplier''s intake note. Staff must not create a substitute medical record. They should seek the authentic record through authorized channels, submit what exists accurately, and assess whether the claim is supportable.

## Knowledge check
1. Does a checklist replace the medical record? No.
2. What must be tracked for an ADR? Scope, deadline, method, submission evidence and outcome.
3. May records be backdated? No.
4. What should denial analysis identify? The actual denial reason and relevant policy.
5. How should recurring issues be addressed? Root-cause corrective action with ownership and effectiveness testing.

## Sources
CMS Medicare Program Integrity Manual, Chapter 5: https://www.cms.gov/Regulations-and-Guidance/Guidance/Manuals/downloads/pim83c05.pdf
CMS Medicare Claims Processing Manual, Chapter 20: https://www.cms.gov/regulations-and-guidance/guidance/manuals/downloads/clm104c20.pdf
CMS DMEPOS General Documentation Requirements: https://www.cms.gov/training-education/medicare-learning-networkr-mln/compliance/medicare-provider-compliance-tips/dmepos-general-documentation-requirements

---
**Editorial status:** Reconstructed curriculum draft. This manuscript is not a compliance certification and must pass current-source verification and automated content QA before publication.


## Building an audit-ready file
Organize the file so a reviewer can follow the transaction without relying on undocumented explanations. Include eligibility and payer verification; item identification and code rationale; applicable policy and effective version; clinical documentation; valid order; face-to-face/WOPD evidence where required; prior authorization outcome where applicable; delivery and POD; refill or continued-need/use evidence where required; claim and remittance; and all ADR/appeal correspondence. Use a file index and confirm that records are legible, complete and attributable. Keep the original records unchanged. If a correction or addendum is received, preserve both the original and the corrected record with clear authorship and dates. After an audit, assign corrective actions to owners, set due dates and test whether the changes prevent recurrence. Training alone is not an adequate corrective action when a system or process defect remains.
','draft',1,'US - Original Medicare Part B DMEPOS','pending_human_review','2027-03-20'
from public.learning_courses c where c.course_code='C2'
on conflict(lesson_code) do nothing;
insert into public.learning_assessments(lesson_id,title,passing_score,max_attempts,is_required,status)
select id,'Introduction to DMEPOS and the Supplier Ecosystem — Knowledge Check',80,3,true,'draft' from public.learning_lessons where lesson_code='C1-L01'
on conflict(lesson_id) do nothing;
insert into public.learning_assessments(lesson_id,title,passing_score,max_attempts,is_required,status)
select id,'Medicare Fundamentals for DMEPOS Suppliers — Knowledge Check',80,3,true,'draft' from public.learning_lessons where lesson_code='C1-L02'
on conflict(lesson_id) do nothing;
insert into public.learning_assessments(lesson_id,title,passing_score,max_attempts,is_required,status)
select id,'DMEPOS Benefit Categories and Medical Necessity — Knowledge Check',80,3,true,'draft' from public.learning_lessons where lesson_code='C1-L03'
on conflict(lesson_id) do nothing;
insert into public.learning_assessments(lesson_id,title,passing_score,max_attempts,is_required,status)
select id,'HCPCS Coding and Product Classification Basics — Knowledge Check',80,3,true,'draft' from public.learning_lessons where lesson_code='C1-L04'
on conflict(lesson_id) do nothing;
insert into public.learning_assessments(lesson_id,title,passing_score,max_attempts,is_required,status)
select id,'The DMEPOS Service and Documentation Lifecycle — Knowledge Check',80,3,true,'draft' from public.learning_lessons where lesson_code='C1-L05'
on conflict(lesson_id) do nothing;
insert into public.learning_assessments(lesson_id,title,passing_score,max_attempts,is_required,status)
select id,'Beneficiary Communication and Supplier Operations — Knowledge Check',80,3,true,'draft' from public.learning_lessons where lesson_code='C1-L06'
on conflict(lesson_id) do nothing;
insert into public.learning_assessments(lesson_id,title,passing_score,max_attempts,is_required,status)
select id,'Medicare Coverage Rules and Policy Research — Knowledge Check',80,3,true,'draft' from public.learning_lessons where lesson_code='C2-L01'
on conflict(lesson_id) do nothing;
insert into public.learning_assessments(lesson_id,title,passing_score,max_attempts,is_required,status)
select id,'Medical Necessity and Clinical Documentation — Knowledge Check',80,3,true,'draft' from public.learning_lessons where lesson_code='C2-L02'
on conflict(lesson_id) do nothing;
insert into public.learning_assessments(lesson_id,title,passing_score,max_attempts,is_required,status)
select id,'Standard Written Orders and Practitioner Requirements — Knowledge Check',80,3,true,'draft' from public.learning_lessons where lesson_code='C2-L03'
on conflict(lesson_id) do nothing;
insert into public.learning_assessments(lesson_id,title,passing_score,max_attempts,is_required,status)
select id,'Face-to-Face Encounters and Written Order Prior to Delivery — Knowledge Check',80,3,true,'draft' from public.learning_lessons where lesson_code='C2-L04'
on conflict(lesson_id) do nothing;
insert into public.learning_assessments(lesson_id,title,passing_score,max_attempts,is_required,status)
select id,'Proof of Delivery, Refills and Record Retention — Knowledge Check',80,3,true,'draft' from public.learning_lessons where lesson_code='C2-L05'
on conflict(lesson_id) do nothing;
insert into public.learning_assessments(lesson_id,title,passing_score,max_attempts,is_required,status)
select id,'Documentation Audits, ADRs and Corrective Action — Knowledge Check',80,3,true,'draft' from public.learning_lessons where lesson_code='C2-L06'
on conflict(lesson_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C1-L01-Q01',1,'Which statement best describes DMEPOS?','single_choice','[{"key":"A","text":"DMEPOS includes durable equipment, prosthetics, orthotics and supplies"},{"key":"B","text":"Only wheelchairs and oxygen equipment"},{"key":"C","text":"All products marketed for medical use"},{"key":"D","text":"Only disposable medical supplies"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C1-L01'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["A"]'::jsonb,'DMEPOS is a broad set of distinct benefit categories; each item still requires applicable coverage analysis.' from public.learning_questions where question_code='C1-L01-Q01'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C1-L01-Q02',2,'Does an item category by itself establish Medicare coverage?','single_choice','[{"key":"A","text":"Yes, always"},{"key":"B","text":"No; benefit category and applicable coverage criteria must be met"},{"key":"C","text":"Only if a practitioner recommends it"},{"key":"D","text":"Only if the supplier stocks it"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C1-L01'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'A category label is not a coverage determination.' from public.learning_questions where question_code='C1-L01-Q02'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C1-L01-Q03',3,'Who administers Medicare policy?','single_choice','[{"key":"A","text":"CMS"},{"key":"B","text":"The product manufacturer"},{"key":"C","text":"The supplier association"},{"key":"D","text":"The beneficiary"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C1-L01'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["A"]'::jsonb,'CMS administers Medicare; DME MACs perform delegated claims functions.' from public.learning_questions where question_code='C1-L01-Q03'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C1-L01-Q04',4,'What is a DME MAC role?','single_choice','[{"key":"A","text":"Manufacture medical equipment"},{"key":"B","text":"Process Original Medicare DMEPOS claims and issue jurisdictional guidance"},{"key":"C","text":"Approve every practitioner order"},{"key":"D","text":"Set manufacturer retail prices"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C1-L01'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'DME MACs process claims and publish applicable jurisdictional guidance.' from public.learning_questions where question_code='C1-L01-Q04'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C1-L01-Q05',5,'What should a supplier do when a marketed product''s coverage is uncertain?','single_choice','[{"key":"A","text":"Rely on advertising"},{"key":"B","text":"Bill the closest code"},{"key":"C","text":"Research the applicable benefit and policy for the item and date"},{"key":"D","text":"Assume coverage if prescribed"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C1-L01'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["C"]'::jsonb,'Marketing does not establish coverage; item-specific policy research is required.' from public.learning_questions where question_code='C1-L01-Q05'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C1-L02-Q01',1,'Which Medicare part commonly covers eligible DMEPOS?','single_choice','[{"key":"A","text":"Part A"},{"key":"B","text":"Part B"},{"key":"C","text":"Part D"},{"key":"D","text":"Part C only"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C1-L02'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'Eligible DMEPOS is generally considered under the Part B medical benefit.' from public.learning_questions where question_code='C1-L02-Q01'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C1-L02-Q02',2,'Does Part B enrollment alone prove that a particular item is covered?','single_choice','[{"key":"A","text":"Yes"},{"key":"B","text":"No; item-specific coverage criteria still apply"},{"key":"C","text":"Only for rentals"},{"key":"D","text":"Only for supplies"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C1-L02'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'Eligibility is separate from item coverage and medical necessity.' from public.learning_questions where question_code='C1-L02-Q02'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C1-L02-Q03',3,'How should a supplier handle a Medicare Advantage beneficiary?','single_choice','[{"key":"A","text":"Always bill the DME MAC"},{"key":"B","text":"Ignore the plan network"},{"key":"C","text":"Verify the plan''s network, authorization and claim rules"},{"key":"D","text":"Treat it as Part D"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C1-L02'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["C"]'::jsonb,'Medicare Advantage has plan-specific operational requirements.' from public.learning_questions where question_code='C1-L02-Q03'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C1-L02-Q04',4,'What does an eligibility response guarantee?','single_choice','[{"key":"A","text":"Payment"},{"key":"B","text":"Coverage of every ordered item"},{"key":"C","text":"Neither item coverage nor payment"},{"key":"D","text":"No deductible"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C1-L02'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["C"]'::jsonb,'Eligibility responses are point-in-time checks, not payment guarantees.' from public.learning_questions where question_code='C1-L02-Q04'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C1-L02-Q05',5,'When should payer type and coverage route be identified?','single_choice','[{"key":"A","text":"After claim denial"},{"key":"B","text":"Before furnishing and billing"},{"key":"C","text":"Only at year end"},{"key":"D","text":"After delivery"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C1-L02'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'Payer verification and applicable rules should be established before furnishing.' from public.learning_questions where question_code='C1-L02-Q05'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C1-L03-Q01',1,'What are the two core coverage questions?','single_choice','[{"key":"A","text":"Whether the supplier stocks it and the price"},{"key":"B","text":"Whether a benefit category applies and whether reasonable-and-necessary criteria are met"},{"key":"C","text":"Whether a practitioner signed and the claim was accepted"},{"key":"D","text":"Whether the item is advertised"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C1-L03'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'Both benefit-category eligibility and applicable coverage criteria must be satisfied.' from public.learning_questions where question_code='C1-L03-Q01'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C1-L03-Q02',2,'Which source contains NCDs and LCDs?','single_choice','[{"key":"A","text":"CMS Medicare Coverage Database"},{"key":"B","text":"Manufacturer catalog"},{"key":"C","text":"Supplier invoice"},{"key":"D","text":"Beneficiary portal only"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C1-L03'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["A"]'::jsonb,'The CMS Medicare Coverage Database is the official search resource for NCDs and LCDs.' from public.learning_questions where question_code='C1-L03-Q02'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C1-L03-Q03',3,'Are LCDs universally identical across DME MAC jurisdictions?','single_choice','[{"key":"A","text":"Yes"},{"key":"B","text":"No"},{"key":"C","text":"Only for rentals"},{"key":"D","text":"Only for oxygen"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C1-L03'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'LCDs are local coverage determinations and apply within defined jurisdictions.' from public.learning_questions where question_code='C1-L03-Q03'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C1-L03-Q04',4,'Does a signed order alone establish medical necessity?','single_choice','[{"key":"A","text":"Yes"},{"key":"B","text":"No"},{"key":"C","text":"Only for high-cost equipment"},{"key":"D","text":"Only when faxed"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C1-L03'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'The order is not a substitute for clinical evidence and coverage criteria.' from public.learning_questions where question_code='C1-L03-Q04'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C1-L03-Q05',5,'What should staff do when policy sources appear to conflict?','single_choice','[{"key":"A","text":"Choose the least restrictive"},{"key":"B","text":"Ignore both"},{"key":"C","text":"Escalate and document the issue"},{"key":"D","text":"Use an old checklist"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C1-L03'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["C"]'::jsonb,'Conflicts should be escalated rather than resolved by guessing.' from public.learning_questions where question_code='C1-L03-Q05'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C1-L04-Q01',1,'Which HCPCS level commonly identifies DMEPOS products?','single_choice','[{"key":"A","text":"Level I only"},{"key":"B","text":"Level II"},{"key":"C","text":"ICD-10 only"},{"key":"D","text":"DRG"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C1-L04'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'HCPCS Level II identifies many products, supplies and services including DMEPOS.' from public.learning_questions where question_code='C1-L04-Q01'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C1-L04-Q02',2,'Does a HCPCS code prove Medicare coverage?','single_choice','[{"key":"A","text":"Yes"},{"key":"B","text":"No"},{"key":"C","text":"Only when a modifier is present"},{"key":"D","text":"Only for new equipment"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C1-L04'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'Coding classification and coverage determination are separate.' from public.learning_questions where question_code='C1-L04-Q02'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C1-L04-Q03',3,'What is the purpose of a modifier?','single_choice','[{"key":"A","text":"Change beneficiary identity"},{"key":"B","text":"Add claim-specific information to a code"},{"key":"C","text":"Replace the order"},{"key":"D","text":"Set the retail price"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C1-L04'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'Modifiers convey additional information about the billed item or circumstance.' from public.learning_questions where question_code='C1-L04-Q03'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C1-L04-Q04',4,'What should billing units reflect?','single_choice','[{"key":"A","text":"Supplier preference"},{"key":"B","text":"Code definition and applicable policy"},{"key":"C","text":"Package size in all cases"},{"key":"D","text":"Manufacturer marketing"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C1-L04'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'Units must follow the code''s defined billing measure and policy.' from public.learning_questions where question_code='C1-L04-Q04'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C1-L04-Q05',5,'Which code version should be used?','single_choice','[{"key":"A","text":"The first code found online"},{"key":"B","text":"The version effective for the date of service"},{"key":"C","text":"The newest code regardless of date"},{"key":"D","text":"The code on a prior unrelated claim"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C1-L04'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'Code sets and instructions change; use the version effective for the service date.' from public.learning_questions where question_code='C1-L04-Q05'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C1-L05-Q01',1,'Is a referral enough to establish coverage?','single_choice','[{"key":"A","text":"Yes"},{"key":"B","text":"No"},{"key":"C","text":"Only if electronic"},{"key":"D","text":"Only if urgent"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C1-L05'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'A referral is a starting point and does not replace coverage research.' from public.learning_questions where question_code='C1-L05-Q01'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C1-L05-Q02',2,'When should coverage and documentation requirements be identified?','single_choice','[{"key":"A","text":"After delivery"},{"key":"B","text":"Before furnishing"},{"key":"C","text":"After payment"},{"key":"D","text":"Only during an audit"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C1-L05'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'Pre-furnishing checks prevent delivery when required conditions are unmet.' from public.learning_questions where question_code='C1-L05-Q02'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C1-L05-Q03',3,'What should proof of delivery represent?','single_choice','[{"key":"A","text":"A planned shipment"},{"key":"B","text":"The actual delivery event and item, as required by policy"},{"key":"C","text":"The supplier''s inventory count"},{"key":"D","text":"A practitioner diagnosis"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C1-L05'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'POD must accurately reflect the actual delivery.' from public.learning_questions where question_code='C1-L05-Q03'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C1-L05-Q04',4,'May supplier staff backdate an order?','single_choice','[{"key":"A","text":"Yes, if a claim is delayed"},{"key":"B","text":"No"},{"key":"C","text":"Only with manager approval"},{"key":"D","text":"Only for rentals"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C1-L05'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'Backdating or falsifying documentation is prohibited.' from public.learning_questions where question_code='C1-L05-Q04'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C1-L05-Q05',5,'What should happen if a substitute product differs materially?','single_choice','[{"key":"A","text":"Bill the original code"},{"key":"B","text":"Reassess coding, coverage and order requirements"},{"key":"C","text":"Do not tell the beneficiary"},{"key":"D","text":"Change the record to match"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C1-L05'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'A substitution may affect item classification, coverage, consent and order requirements.' from public.learning_questions where question_code='C1-L05-Q05'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C1-L06-Q01',1,'Should staff promise Medicare payment before adjudication?','single_choice','[{"key":"A","text":"Yes, to reassure the beneficiary"},{"key":"B","text":"No; explain estimates and uncertainty accurately"},{"key":"C","text":"Only when a card is shown"},{"key":"D","text":"Only for rentals"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C1-L06'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'Payment should not be guaranteed before the payer adjudicates the claim.' from public.learning_questions where question_code='C1-L06-Q01'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C1-L06-Q02',2,'What does minimum necessary mean for PHI?','single_choice','[{"key":"A","text":"Share all records with all staff"},{"key":"B","text":"Limit access and disclosure to what is needed and permitted"},{"key":"C","text":"Never use electronic records"},{"key":"D","text":"Send records by personal email"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C1-L06'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'HIPAA''s minimum-necessary principle limits PHI use and disclosure where applicable.' from public.learning_questions where question_code='C1-L06-Q02'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C1-L06-Q03',3,'Should complaints be deleted once resolved?','single_choice','[{"key":"A","text":"Yes"},{"key":"B","text":"No; retain according to policy"},{"key":"C","text":"Only if the beneficiary requests"},{"key":"D","text":"Only if no refund is due"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C1-L06'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'Complaint records support accountability and required retention.' from public.learning_questions where question_code='C1-L06-Q03'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C1-L06-Q04',4,'Which issue requires escalation?','single_choice','[{"key":"A","text":"Routine delivery confirmation"},{"key":"B","text":"Potential safety event, fraud, privacy incident or coercion"},{"key":"C","text":"A standard product question"},{"key":"D","text":"A scheduled follow-up"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C1-L06'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'Safety, fraud, privacy and coercion issues require prompt escalation.' from public.learning_questions where question_code='C1-L06-Q04'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C1-L06-Q05',5,'What is a good operational handoff?','single_choice','[{"key":"A","text":"A verbal note with no owner"},{"key":"B","text":"Accurate status, open actions and accountable ownership"},{"key":"C","text":"Only the beneficiary''s name"},{"key":"D","text":"A copy of the invoice only"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C1-L06'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'Handoffs should communicate the relevant status and next action owner.' from public.learning_questions where question_code='C1-L06-Q05'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C2-L01-Q01',1,'Where should staff search for NCDs and LCDs?','single_choice','[{"key":"A","text":"CMS Medicare Coverage Database"},{"key":"B","text":"Supplier CRM notes"},{"key":"C","text":"Manufacturer website only"},{"key":"D","text":"A prior claim"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C2-L01'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["A"]'::jsonb,'The CMS Medicare Coverage Database is the official coverage-policy search resource.' from public.learning_questions where question_code='C2-L01-Q01'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C2-L01-Q02',2,'What determines which policy version applies?','single_choice','[{"key":"A","text":"The day the claim is reviewed"},{"key":"B","text":"The date of service and policy effective period"},{"key":"C","text":"The supplier''s training date"},{"key":"D","text":"The current calendar year only"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C2-L01'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'Policy effective dates must be matched to the service date.' from public.learning_questions where question_code='C2-L01-Q02'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C2-L01-Q03',3,'Do LCDs apply identically nationwide?','single_choice','[{"key":"A","text":"Yes"},{"key":"B","text":"No; jurisdiction matters"},{"key":"C","text":"Only for new beneficiaries"},{"key":"D","text":"Only for rentals"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C2-L01'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'LCDs are local determinations applicable within contractor jurisdictions.' from public.learning_questions where question_code='C2-L01-Q03'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C2-L01-Q04',4,'Does absence of an LCD guarantee coverage?','single_choice','[{"key":"A","text":"Yes"},{"key":"B","text":"No; other national and statutory requirements still apply"},{"key":"C","text":"Only if HCPCS exists"},{"key":"D","text":"Only if prior authorization is approved"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C2-L01'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'No LCD does not mean automatic coverage.' from public.learning_questions where question_code='C2-L01-Q04'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C2-L01-Q05',5,'What belongs in a reproducible research record?','single_choice','[{"key":"A","text":"Only a search screenshot"},{"key":"B","text":"Source, URL, version/effective date, jurisdiction, checked date and relevance"},{"key":"C","text":"Only the code"},{"key":"D","text":"Only the reviewer''s initials"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C2-L01'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'A research record should allow another reviewer to reproduce the decision.' from public.learning_questions where question_code='C2-L01-Q05'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C2-L02-Q01',1,'Is a diagnosis code always sufficient to prove medical necessity?','single_choice','[{"key":"A","text":"Yes"},{"key":"B","text":"No; required clinical findings and policy criteria may also apply"},{"key":"C","text":"Only for purchase"},{"key":"D","text":"Only for supplies"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C2-L02'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'A diagnosis alone may not establish item-specific criteria.' from public.learning_questions where question_code='C2-L02-Q01'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C2-L02-Q02',2,'Can supplier intake notes replace practitioner clinical findings when those are required?','single_choice','[{"key":"A","text":"Yes"},{"key":"B","text":"No"},{"key":"C","text":"Only if signed by supplier"},{"key":"D","text":"Only if the claim is urgent"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C2-L02'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'Supplier notes cannot substitute for required practitioner records.' from public.learning_questions where question_code='C2-L02-Q02'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C2-L02-Q03',3,'What should staff do when the clinical record conflicts with the requested item?','single_choice','[{"key":"A","text":"Ignore the discrepancy"},{"key":"B","text":"Resolve it through authorized clarification before proceeding"},{"key":"C","text":"Change the clinical record"},{"key":"D","text":"Bill a different item without review"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C2-L02'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'The record must support the item actually furnished.' from public.learning_questions where question_code='C2-L02-Q03'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C2-L02-Q04',4,'May supplier staff create a clinical addendum for the practitioner?','single_choice','[{"key":"A","text":"Yes"},{"key":"B","text":"No"},{"key":"C","text":"Only if practitioner is unavailable"},{"key":"D","text":"Only after claim denial"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C2-L02'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'Clinical records must be authored by the responsible professional.' from public.learning_questions where question_code='C2-L02-Q04'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C2-L02-Q05',5,'Where are item-specific medical necessity criteria generally located?','single_choice','[{"key":"A","text":"Applicable NCD/LCD and related policy article"},{"key":"B","text":"Supplier marketing brochure"},{"key":"C","text":"Shipping label"},{"key":"D","text":"Paddle invoice"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C2-L02'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["A"]'::jsonb,'Coverage policies and related articles set item-specific criteria.' from public.learning_questions where question_code='C2-L02-Q05'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C2-L03-Q01',1,'Which item is a required SWO element?','single_choice','[{"key":"A","text":"Beneficiary name or MBI"},{"key":"B","text":"Supplier marketing slogan"},{"key":"C","text":"Retail price"},{"key":"D","text":"Delivery driver''s license"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C2-L03'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["A"]'::jsonb,'Correct answer: A. Beneficiary name or MBI is a required identifying element of the Standard Written Order; the remaining required elements are specified in CMS guidance.' from public.learning_questions where question_code='C2-L03-Q01'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C2-L03-Q02',2,'When must a general SWO be communicated to the supplier?','single_choice','[{"key":"A","text":"After payment"},{"key":"B","text":"Before claim submission"},{"key":"C","text":"Only after audit"},{"key":"D","text":"Within seven years"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C2-L03'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'General SWO communication is required before claim submission.' from public.learning_questions where question_code='C2-L03-Q02'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C2-L03-Q03',3,'For a WOPD-listed item, when must the completed order be received?','single_choice','[{"key":"A","text":"After delivery"},{"key":"B","text":"Before delivery"},{"key":"C","text":"After claim adjudication"},{"key":"D","text":"At annual renewal"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C2-L03'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'WOPD must be communicated before delivery.' from public.learning_questions where question_code='C2-L03-Q03'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C2-L03-Q04',4,'Can supplier staff sign the treating practitioner''s order?','single_choice','[{"key":"A","text":"Yes"},{"key":"B","text":"No"},{"key":"C","text":"Only with verbal permission"},{"key":"D","text":"Only for refills"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C2-L03'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'The required practitioner signature cannot be replaced by supplier signature.' from public.learning_questions where question_code='C2-L03-Q04'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C2-L03-Q05',5,'May an order be backdated to meet a deadline?','single_choice','[{"key":"A","text":"Yes, if the item was needed"},{"key":"B","text":"No"},{"key":"C","text":"Only for rentals"},{"key":"D","text":"Only with a note"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C2-L03'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'Records must preserve the true date and author.' from public.learning_questions where question_code='C2-L03-Q05'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C2-L04-Q01',1,'Is the CMS Required List static forever?','single_choice','[{"key":"A","text":"Yes"},{"key":"B","text":"No; verify the list effective for the date of service"},{"key":"C","text":"Only for oxygen"},{"key":"D","text":"Only for new suppliers"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C2-L04'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'The list can change and must be checked for the relevant date.' from public.learning_questions where question_code='C2-L04-Q01'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C2-L04-Q02',2,'What is the general face-to-face encounter lookback for listed items?','single_choice','[{"key":"A","text":"Within six months before the order"},{"key":"B","text":"Within two years after delivery"},{"key":"C","text":"Any time in the beneficiary''s life"},{"key":"D","text":"Only after claim submission"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C2-L04'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["A"]'::jsonb,'The encounter must occur within the applicable six-month period before the order.' from public.learning_questions where question_code='C2-L04-Q02'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C2-L04-Q03',3,'When must WOPD reach the supplier?','single_choice','[{"key":"A","text":"Before delivery"},{"key":"B","text":"After delivery"},{"key":"C","text":"Before appeal"},{"key":"D","text":"After payment"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C2-L04'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["A"]'::jsonb,'The completed order must be communicated before delivery for listed items.' from public.learning_questions where question_code='C2-L04-Q03'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C2-L04-Q04',4,'Is prior authorization the same as WOPD?','single_choice','[{"key":"A","text":"Yes"},{"key":"B","text":"No; they are separate requirements"},{"key":"C","text":"Only for rentals"},{"key":"D","text":"Only for accessories"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C2-L04'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'Prior authorization and WOPD are distinct controls.' from public.learning_questions where question_code='C2-L04-Q04'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C2-L04-Q05',5,'What should staff do if a required pre-delivery condition is missing?','single_choice','[{"key":"A","text":"Deliver and fix later"},{"key":"B","text":"Hold delivery and resolve the requirement"},{"key":"C","text":"Backdate the record"},{"key":"D","text":"Submit a claim anyway"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C2-L04'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'A missed pre-delivery condition cannot simply be cured after delivery.' from public.learning_questions where question_code='C2-L04-Q05'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C2-L05-Q01',1,'What does POD establish?','single_choice','[{"key":"A","text":"The beneficiary''s diagnosis"},{"key":"B","text":"Actual delivery in accordance with applicable requirements"},{"key":"C","text":"The item is medically necessary"},{"key":"D","text":"The claim will be paid"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C2-L05'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'POD evidences the actual delivery event.' from public.learning_questions where question_code='C2-L05-Q01'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C2-L05-Q02',2,'What is the general POD retention period?','single_choice','[{"key":"A","text":"One year"},{"key":"B","text":"Three years"},{"key":"C","text":"Seven years from date of service"},{"key":"D","text":"Indefinitely in every case"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C2-L05'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["C"]'::jsonb,'CMS/DME MAC guidance generally requires POD retention for seven years from date of service.' from public.learning_questions where question_code='C2-L05-Q02'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C2-L05-Q03',3,'When must refill need be confirmed?','single_choice','[{"key":"A","text":"Within 30 calendar days of expected end of current supply"},{"key":"B","text":"Only after the new supply ships"},{"key":"C","text":"At annual enrollment"},{"key":"D","text":"Within 90 days after delivery"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C2-L05'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["A"]'::jsonb,'Affirmative refill confirmation must be obtained within the specified 30-day window.' from public.learning_questions where question_code='C2-L05-Q03'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C2-L05-Q04',4,'How early may a shipped refill be delivered?','single_choice','[{"key":"A","text":"Any time"},{"key":"B","text":"No earlier than 10 calendar days before expected run-out"},{"key":"C","text":"30 days early"},{"key":"D","text":"Only on the run-out date"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C2-L05'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'The refill cannot be delivered earlier than 10 calendar days before expected exhaustion.' from public.learning_questions where question_code='C2-L05-Q04'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C2-L05-Q05',5,'Can automatic shipment replace affirmative refill confirmation?','single_choice','[{"key":"A","text":"Yes"},{"key":"B","text":"No"},{"key":"C","text":"Only if beneficiary enrolled once"},{"key":"D","text":"Only for recurring supplies"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C2-L05'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'Standing schedules and blanket consent do not replace required affirmative contact.' from public.learning_questions where question_code='C2-L05-Q05'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C2-L06-Q01',1,'Does a pre-bill checklist replace underlying medical records?','single_choice','[{"key":"A","text":"Yes"},{"key":"B","text":"No"},{"key":"C","text":"Only for low-cost items"},{"key":"D","text":"Only if signed"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C2-L06'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'A checklist supports review but is not the evidence itself.' from public.learning_questions where question_code='C2-L06-Q01'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C2-L06-Q02',2,'What should be tracked for an ADR?','single_choice','[{"key":"A","text":"Only the claim amount"},{"key":"B","text":"Scope, deadline, submission method, proof of submission and outcome"},{"key":"C","text":"Only the practitioner''s name"},{"key":"D","text":"Only the denial code"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C2-L06'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'A complete ADR workflow tracks the request and response lifecycle.' from public.learning_questions where question_code='C2-L06-Q02'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C2-L06-Q03',3,'May records be backdated to address an ADR?','single_choice','[{"key":"A","text":"Yes"},{"key":"B","text":"No"},{"key":"C","text":"Only with supervisor approval"},{"key":"D","text":"Only if the order existed verbally"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C2-L06'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'Falsifying or backdating records is prohibited.' from public.learning_questions where question_code='C2-L06-Q03'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C2-L06-Q04',4,'What should denial analysis identify first?','single_choice','[{"key":"A","text":"The actual denial reason and applicable policy"},{"key":"B","text":"The most expensive code"},{"key":"C","text":"The supplier''s sales target"},{"key":"D","text":"The beneficiary''s age only"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C2-L06'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["A"]'::jsonb,'Appeal analysis must address the actual reason and governing requirements.' from public.learning_questions where question_code='C2-L06-Q04'
on conflict(question_id) do nothing;
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C2-L06-Q05',5,'How should recurring documentation failures be addressed?','single_choice','[{"key":"A","text":"Ignore isolated cases"},{"key":"B","text":"Root-cause corrective action with owner and effectiveness testing"},{"key":"C","text":"Delete old claims"},{"key":"D","text":"Change templates without monitoring"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id where l.lesson_code='C2-L06'
on conflict(question_code) do nothing;
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select id,'["B"]'::jsonb,'Corrective action should address root causes and test whether changes work.' from public.learning_questions where question_code='C2-L06-Q05'
on conflict(question_id) do nothing;
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,source_version,published_or_effective_date,valid_through,last_checked_at,verification_notes,is_current)
select id,'CMS DMEPOS Information Center','https://www.cms.gov/medicare/enrollment-renewal/providers-suppliers/information-centers/dmepos','official_guidance','US - Original Medicare Part B DMEPOS','CMS page current as checked 2026-12-20',null,null,now(),'Updated to current CMS DMEPOS Information Center; automated reachability verified against CMS search result on 2026-12-20.',true
from public.learning_lessons where lesson_code='C1-L01'
and not exists(select 1 from public.learning_lesson_sources x where x.lesson_id=learning_lessons.id and x.source_url='https://www.cms.gov/medicare/enrollment-renewal/providers-suppliers/information-centers/dmepos');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,source_version,published_or_effective_date,valid_through,last_checked_at,verification_notes,is_current)
select id,'Primary official CMS source','https://www.medicare.gov/coverage','official_guidance','US - Original Medicare Part B DMEPOS','Current source URL; effective-date verification pending',null,null,now(),'Official source assigned to draft curriculum; automated live verification and effective-date validation required before publication.',true
from public.learning_lessons where lesson_code='C1-L01'
and not exists(select 1 from public.learning_lesson_sources x where x.lesson_id=learning_lessons.id and x.source_url='https://www.medicare.gov/coverage');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,source_version,published_or_effective_date,valid_through,last_checked_at,verification_notes,is_current)
select id,'Primary official CMS source','https://www.medicare.gov/basics/get-started-with-medicare','official_guidance','US - Original Medicare Part B DMEPOS','Current source URL; effective-date verification pending',null,null,now(),'Official source assigned to draft curriculum; automated live verification and effective-date validation required before publication.',true
from public.learning_lessons where lesson_code='C1-L02'
and not exists(select 1 from public.learning_lesson_sources x where x.lesson_id=learning_lessons.id and x.source_url='https://www.medicare.gov/basics/get-started-with-medicare');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,source_version,published_or_effective_date,valid_through,last_checked_at,verification_notes,is_current)
select id,'Related official CMS source','https://www.medicare.gov/health-drug-plans/health-plans','official_guidance','US - Original Medicare Part B DMEPOS','Current source URL; effective-date verification pending',null,null,now(),'Official source assigned to draft curriculum; automated live verification and effective-date validation required before publication.',true
from public.learning_lessons where lesson_code='C1-L02'
and not exists(select 1 from public.learning_lesson_sources x where x.lesson_id=learning_lessons.id and x.source_url='https://www.medicare.gov/health-drug-plans/health-plans');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,source_version,published_or_effective_date,valid_through,last_checked_at,verification_notes,is_current)
select id,'Related official CMS source','https://www.cms.gov/medicare-coverage-database/','official_guidance','US - Original Medicare Part B DMEPOS','Current source URL; effective-date verification pending',null,null,now(),'Official source assigned to draft curriculum; automated live verification and effective-date validation required before publication.',true
from public.learning_lessons where lesson_code='C1-L03'
and not exists(select 1 from public.learning_lesson_sources x where x.lesson_id=learning_lessons.id and x.source_url='https://www.cms.gov/medicare-coverage-database/');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,source_version,published_or_effective_date,valid_through,last_checked_at,verification_notes,is_current)
select id,'Primary official CMS source','https://www.ssa.gov/OP_Home/ssact/title18/1861.htm','official_guidance','US - Original Medicare Part B DMEPOS','Current source URL; effective-date verification pending',null,null,now(),'Official source assigned to draft curriculum; automated live verification and effective-date validation required before publication.',true
from public.learning_lessons where lesson_code='C1-L03'
and not exists(select 1 from public.learning_lesson_sources x where x.lesson_id=learning_lessons.id and x.source_url='https://www.ssa.gov/OP_Home/ssact/title18/1861.htm');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,source_version,published_or_effective_date,valid_through,last_checked_at,verification_notes,is_current)
select id,'Primary official CMS source','https://www.cms.gov/medicare/coding-billing/healthcare-common-procedure-system','official_guidance','US - Original Medicare Part B DMEPOS','Current source URL; effective-date verification pending',null,null,now(),'Official source assigned to draft curriculum; automated live verification and effective-date validation required before publication.',true
from public.learning_lessons where lesson_code='C1-L04'
and not exists(select 1 from public.learning_lesson_sources x where x.lesson_id=learning_lessons.id and x.source_url='https://www.cms.gov/medicare/coding-billing/healthcare-common-procedure-system');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,source_version,published_or_effective_date,valid_through,last_checked_at,verification_notes,is_current)
select id,'CMS DMEPOS Information Center','https://www.cms.gov/medicare/enrollment-renewal/providers-suppliers/information-centers/dmepos','official_guidance','US - Original Medicare Part B DMEPOS','CMS page current as checked 2026-12-20',null,null,now(),'Updated to current CMS DMEPOS Information Center; automated reachability verified against CMS search result on 2026-12-20.',true
from public.learning_lessons where lesson_code='C1-L04'
and not exists(select 1 from public.learning_lesson_sources x where x.lesson_id=learning_lessons.id and x.source_url='https://www.cms.gov/medicare/enrollment-renewal/providers-suppliers/information-centers/dmepos');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,source_version,published_or_effective_date,valid_through,last_checked_at,verification_notes,is_current)
select id,'Primary official CMS source','https://www.cms.gov/training-education/medicare-learning-networkr-mln/compliance/medicare-provider-compliance-tips/dmepos-general-documentation-requirements','official_guidance','US - Original Medicare Part B DMEPOS','Current source URL; effective-date verification pending',null,null,now(),'Official source assigned to draft curriculum; automated live verification and effective-date validation required before publication.',true
from public.learning_lessons where lesson_code='C1-L05'
and not exists(select 1 from public.learning_lesson_sources x where x.lesson_id=learning_lessons.id and x.source_url='https://www.cms.gov/training-education/medicare-learning-networkr-mln/compliance/medicare-provider-compliance-tips/dmepos-general-documentation-requirements');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,source_version,published_or_effective_date,valid_through,last_checked_at,verification_notes,is_current)
select id,'Related official CMS source','https://www.ecfr.gov/current/title-42/chapter-IV/subchapter-B/part-424/section-424.57','official_guidance','US - Original Medicare Part B DMEPOS','Current source URL; effective-date verification pending',null,null,now(),'Official source assigned to draft curriculum; automated live verification and effective-date validation required before publication.',true
from public.learning_lessons where lesson_code='C1-L05'
and not exists(select 1 from public.learning_lesson_sources x where x.lesson_id=learning_lessons.id and x.source_url='https://www.ecfr.gov/current/title-42/chapter-IV/subchapter-B/part-424/section-424.57');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,source_version,published_or_effective_date,valid_through,last_checked_at,verification_notes,is_current)
select id,'Primary official CMS source','https://www.ecfr.gov/current/title-42/chapter-IV/subchapter-B/part-424/section-424.57','official_guidance','US - Original Medicare Part B DMEPOS','Current source URL; effective-date verification pending',null,null,now(),'Official source assigned to draft curriculum; automated live verification and effective-date validation required before publication.',true
from public.learning_lessons where lesson_code='C1-L06'
and not exists(select 1 from public.learning_lesson_sources x where x.lesson_id=learning_lessons.id and x.source_url='https://www.ecfr.gov/current/title-42/chapter-IV/subchapter-B/part-424/section-424.57');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,source_version,published_or_effective_date,valid_through,last_checked_at,verification_notes,is_current)
select id,'Related official CMS source','https://www.hhs.gov/hipaa/for-professionals/index.html','official_guidance','US - Original Medicare Part B DMEPOS','Current source URL; effective-date verification pending',null,null,now(),'Official source assigned to draft curriculum; automated live verification and effective-date validation required before publication.',true
from public.learning_lessons where lesson_code='C1-L06'
and not exists(select 1 from public.learning_lesson_sources x where x.lesson_id=learning_lessons.id and x.source_url='https://www.hhs.gov/hipaa/for-professionals/index.html');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,source_version,published_or_effective_date,valid_through,last_checked_at,verification_notes,is_current)
select id,'Primary official CMS source','https://www.cms.gov/medicare-coverage-database/','official_guidance','US - Original Medicare Part B DMEPOS','Current source URL; effective-date verification pending',null,null,now(),'Official source assigned to draft curriculum; automated live verification and effective-date validation required before publication.',true
from public.learning_lessons where lesson_code='C2-L01'
and not exists(select 1 from public.learning_lesson_sources x where x.lesson_id=learning_lessons.id and x.source_url='https://www.cms.gov/medicare-coverage-database/');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,source_version,published_or_effective_date,valid_through,last_checked_at,verification_notes,is_current)
select id,'CMS DMEPOS Information Center','https://www.cms.gov/medicare/enrollment-renewal/providers-suppliers/information-centers/dmepos','official_guidance','US - Original Medicare Part B DMEPOS','CMS page current as checked 2026-12-20',null,null,now(),'Updated to current CMS DMEPOS Information Center; automated reachability verified against CMS search result on 2026-12-20.',true
from public.learning_lessons where lesson_code='C2-L01'
and not exists(select 1 from public.learning_lesson_sources x where x.lesson_id=learning_lessons.id and x.source_url='https://www.cms.gov/medicare/enrollment-renewal/providers-suppliers/information-centers/dmepos');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,source_version,published_or_effective_date,valid_through,last_checked_at,verification_notes,is_current)
select id,'Related official CMS source','https://www.cms.gov/Regulations-and-Guidance/Guidance/Manuals/downloads/pim83c05.pdf','official_guidance','US - Original Medicare Part B DMEPOS','Current source URL; effective-date verification pending',null,null,now(),'Official source assigned to draft curriculum; automated live verification and effective-date validation required before publication.',true
from public.learning_lessons where lesson_code='C2-L02'
and not exists(select 1 from public.learning_lesson_sources x where x.lesson_id=learning_lessons.id and x.source_url='https://www.cms.gov/Regulations-and-Guidance/Guidance/Manuals/downloads/pim83c05.pdf');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,source_version,published_or_effective_date,valid_through,last_checked_at,verification_notes,is_current)
select id,'Primary official CMS source','https://www.cms.gov/training-education/medicare-learning-networkr-mln/compliance/medicare-provider-compliance-tips/dmepos-general-documentation-requirements','official_guidance','US - Original Medicare Part B DMEPOS','Current source URL; effective-date verification pending',null,null,now(),'Official source assigned to draft curriculum; automated live verification and effective-date validation required before publication.',true
from public.learning_lessons where lesson_code='C2-L02'
and not exists(select 1 from public.learning_lesson_sources x where x.lesson_id=learning_lessons.id and x.source_url='https://www.cms.gov/training-education/medicare-learning-networkr-mln/compliance/medicare-provider-compliance-tips/dmepos-general-documentation-requirements');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,source_version,published_or_effective_date,valid_through,last_checked_at,verification_notes,is_current)
select id,'Primary official CMS source','https://www.cms.gov/data-research/monitoring-programs/medicare-fee-service-compliance-programs/medical-review-and-education/dmepos-order-requirements','official_guidance','US - Original Medicare Part B DMEPOS','Current source URL; effective-date verification pending',null,null,now(),'Official source assigned to draft curriculum; automated live verification and effective-date validation required before publication.',true
from public.learning_lessons where lesson_code='C2-L03'
and not exists(select 1 from public.learning_lesson_sources x where x.lesson_id=learning_lessons.id and x.source_url='https://www.cms.gov/data-research/monitoring-programs/medicare-fee-service-compliance-programs/medical-review-and-education/dmepos-order-requirements');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,source_version,published_or_effective_date,valid_through,last_checked_at,verification_notes,is_current)
select id,'Related official CMS source','https://www.cms.gov/medicare-coverage-database/view/article.aspx?articleid=55426','official_guidance','US - Original Medicare Part B DMEPOS','Current source URL; effective-date verification pending',null,null,now(),'Official source assigned to draft curriculum; automated live verification and effective-date validation required before publication.',true
from public.learning_lessons where lesson_code='C2-L03'
and not exists(select 1 from public.learning_lesson_sources x where x.lesson_id=learning_lessons.id and x.source_url='https://www.cms.gov/medicare-coverage-database/view/article.aspx?articleid=55426');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,source_version,published_or_effective_date,valid_through,last_checked_at,verification_notes,is_current)
select id,'Primary official CMS source','https://www.cms.gov/data-research/monitoring-programs/medicare-fee-service-compliance-programs/medical-review-and-education/dmepos-order-requirements','official_guidance','US - Original Medicare Part B DMEPOS','Current source URL; effective-date verification pending',null,null,now(),'Official source assigned to draft curriculum; automated live verification and effective-date validation required before publication.',true
from public.learning_lessons where lesson_code='C2-L04'
and not exists(select 1 from public.learning_lesson_sources x where x.lesson_id=learning_lessons.id and x.source_url='https://www.cms.gov/data-research/monitoring-programs/medicare-fee-service-compliance-programs/medical-review-and-education/dmepos-order-requirements');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,source_version,published_or_effective_date,valid_through,last_checked_at,verification_notes,is_current)
select id,'CMS Prior Authorization Process for Certain DMEPOS Items','https://www.cms.gov/data-research/monitoring-programs/medicare-fee-service-compliance-programs/prior-authorization-and-pre-claim-review-initiatives/prior-authorization-process-certain-durable-medical-equipment-prosthetics-orthotics-and-supplies','official_guidance','US - Original Medicare Part B DMEPOS','CMS page current as checked 2026-12-20',null,null,now(),'Updated to current CMS prior authorization program page; includes 2026 list updates and effective dates.',true
from public.learning_lessons where lesson_code='C2-L04'
and not exists(select 1 from public.learning_lesson_sources x where x.lesson_id=learning_lessons.id and x.source_url='https://www.cms.gov/data-research/monitoring-programs/medicare-fee-service-compliance-programs/prior-authorization-and-pre-claim-review-initiatives/prior-authorization-process-certain-durable-medical-equipment-prosthetics-orthotics-and-supplies');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,source_version,published_or_effective_date,valid_through,last_checked_at,verification_notes,is_current)
select id,'CMS Probationary Prior Authorization for Newly Enrolled DMEPOS Suppliers','https://www.cms.gov/data-research/monitoring-programs/medicare-fee-service-compliance-programs/prior-authorization-pre-claim-review-initiatives/probationary-prior-authorization-process-newly-enrolled-suppliers-certain-durable-medical-equipment','official_guidance','US - Original Medicare Part B DMEPOS','CMS program effective 2026-10-15; page checked 2026-12-20',null,null,now(),'CMS page confirms probationary prior authorization began 2026-10-15 for newly enrolled suppliers and specified changes of ownership.',true
from public.learning_lessons where lesson_code='C2-L04'
and not exists(select 1 from public.learning_lesson_sources x where x.lesson_id=learning_lessons.id and x.source_url='https://www.cms.gov/data-research/monitoring-programs/medicare-fee-service-compliance-programs/prior-authorization-pre-claim-review-initiatives/probationary-prior-authorization-process-newly-enrolled-suppliers-certain-durable-medical-equipment');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,source_version,published_or_effective_date,valid_through,last_checked_at,verification_notes,is_current)
select id,'Primary official CMS source','https://www.cms.gov/dmepos-refill-requirements','official_guidance','US - Original Medicare Part B DMEPOS','Current source URL; effective-date verification pending',null,null,now(),'Official source assigned to draft curriculum; automated live verification and effective-date validation required before publication.',true
from public.learning_lessons where lesson_code='C2-L05'
and not exists(select 1 from public.learning_lesson_sources x where x.lesson_id=learning_lessons.id and x.source_url='https://www.cms.gov/dmepos-refill-requirements');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,source_version,published_or_effective_date,valid_through,last_checked_at,verification_notes,is_current)
select id,'Related official CMS source','https://www.cms.gov/medicare-coverage-database/view/article.aspx?articleid=55426','official_guidance','US - Original Medicare Part B DMEPOS','Current source URL; effective-date verification pending',null,null,now(),'Official source assigned to draft curriculum; automated live verification and effective-date validation required before publication.',true
from public.learning_lessons where lesson_code='C2-L05'
and not exists(select 1 from public.learning_lesson_sources x where x.lesson_id=learning_lessons.id and x.source_url='https://www.cms.gov/medicare-coverage-database/view/article.aspx?articleid=55426');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,source_version,published_or_effective_date,valid_through,last_checked_at,verification_notes,is_current)
select id,'Related official CMS source','https://www.cms.gov/regulations-and-guidance/guidance/manuals/downloads/clm104c20.pdf','official_guidance','US - Original Medicare Part B DMEPOS','Current source URL; effective-date verification pending',null,null,now(),'Official source assigned to draft curriculum; automated live verification and effective-date validation required before publication.',true
from public.learning_lessons where lesson_code='C2-L06'
and not exists(select 1 from public.learning_lesson_sources x where x.lesson_id=learning_lessons.id and x.source_url='https://www.cms.gov/regulations-and-guidance/guidance/manuals/downloads/clm104c20.pdf');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,source_version,published_or_effective_date,valid_through,last_checked_at,verification_notes,is_current)
select id,'Primary official CMS source','https://www.cms.gov/Regulations-and-Guidance/Guidance/Manuals/downloads/pim83c05.pdf','official_guidance','US - Original Medicare Part B DMEPOS','Current source URL; effective-date verification pending',null,null,now(),'Official source assigned to draft curriculum; automated live verification and effective-date validation required before publication.',true
from public.learning_lessons where lesson_code='C2-L06'
and not exists(select 1 from public.learning_lesson_sources x where x.lesson_id=learning_lessons.id and x.source_url='https://www.cms.gov/Regulations-and-Guidance/Guidance/Manuals/downloads/pim83c05.pdf');
commit;
