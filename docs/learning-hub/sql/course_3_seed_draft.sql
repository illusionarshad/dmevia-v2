-- DMEvia Course 3 seed data — DRAFT ONLY; do not apply until migration and content approval.
-- Creates one course, six draft lessons, source references, six draft assessments,
-- 30 draft MCQs, and private answer keys. No lesson is published.
-- Prerequisite: schema proposal reviewed and tested in a non-production database.
begin;
insert into public.learning_courses
(course_code,slug,title,description,level,estimated_minutes,status,version,jurisdiction)
values ('C3','billing-claims-reimbursement','Billing, Claims and Reimbursement',
 'Medicare DMEPOS billing, claims submission, denials, reimbursement and revenue cycle operations.',
 'intermediate',220,'draft',1,'US - Original Medicare Part B DMEPOS')
on conflict (course_code) do update set title=excluded.title,description=excluded.description,
 level=excluded.level,estimated_minutes=excluded.estimated_minutes,status='draft',
 jurisdiction=excluded.jurisdiction,updated_at=now();
insert into public.learning_lessons
(course_id,lesson_code,slug,title,summary,sequence_no,estimated_minutes,content_markdown,status,version,jurisdiction,regulatory_verified_at,regulatory_review_status,next_review_due)
select c.id,'C3-L01','billing-fundamentals','Medicare DMEPOS Billing Fundamentals',
'Revised Course 3 manuscript; source-checked with final human compliance approval pending.',
1,30,'# C3-L01 — Medicare DMEPOS Billing Fundamentals
**Version:** 2.0 — regulatory correction  
**Reviewed:** 2026-12-18  
**Jurisdiction:** Original Medicare Part B DMEPOS; national CMS rules plus applicable DME MAC LCDs and policy articles  
**Status:** Revised draft; final human compliance approval required

## Learning objectives
Learners will explain the DMEPOS benefit and claims lifecycle; distinguish an order from proof of coverage; identify the core documentation set; and apply documentation retention and refill controls.

## 1. Medicare DMEPOS benefit
Medicare Part B may cover eligible durable medical equipment, prosthetics, orthotics and supplies when the item meets the applicable statutory benefit category and reasonable-and-necessary requirements. Coverage is item-, beneficiary-, date-, and policy-specific. A practitioner order by itself does not establish coverage or guarantee payment.

Before furnishing and billing, verify the applicable National Coverage Determination (NCD), Local Coverage Determination (LCD), related DME MAC policy article, Standard Documentation Requirements article, coding instructions, supplier enrollment/accreditation requirements, and any prior authorization requirement.

## 2. Standard Written Order (SWO)
A written order/prescription from the treating practitioner is a condition of payment for Medicare-billed DMEPOS. The SWO must contain:
- Beneficiary name or Medicare Beneficiary Identifier (MBI);
- Order date;
- General description of the item (narrative, HCPCS code, HCPCS narrative, or brand/model);
- Quantity, when applicable;
- Treating practitioner name or NPI; and
- Treating practitioner''s signature.

The SWO must be communicated to the supplier before claim submission. For items on the Required Face-to-Face Encounter and Written Order Prior to Delivery list, the completed order must be communicated before delivery. The face-to-face and WOPD list is dynamic; staff must consult the live CMS list and current DME MAC instructions rather than a copied static list.

A new order is generally required for purchases and initial rentals, when the order changes, when an item is replaced, and in specified supplier-transfer or policy-specific circumstances.

## 3. Supporting documentation
The applicable documentation may include:
- Medical record evidence supporting the item and applicable coverage criteria;
- Face-to-face encounter documentation when required;
- WOPD when required;
- Correct coding and modifiers;
- Proof of delivery (POD);
- Prior authorization records when applicable; and
- Continued need/use evidence where required by the policy.

Suppliers must retain POD for seven years from the date of service and provide it to the DME MAC on request. Follow the specific POD elements and delivery method requirements in the applicable DME MAC policy.

**CMN/DIF correction:** Certificates of Medical Necessity (CMNs) and DME Information Forms (DIFs) are not required for dates of service on or after January 1, 2023. Do not teach them as current routine claim attachments. Historical dates of service may have different rules.

## 4. Refill controls
For refillable DMEPOS supplies, suppliers must contact the beneficiary or representative and obtain affirmative confirmation of need within 30 calendar days of the expected end of the current supply. Do not automatically ship refills based on a standing schedule or prior blanket authorization. For shipped items, document beneficiary name, contact date, item requested, and affirmative response before dispensing. Do not deliver the refill earlier than 10 calendar days before the current supply is expected to run out.

## 5. Claims lifecycle
1. Verify beneficiary eligibility and other coverage.
2. Identify applicable NCD/LCD/policy article and prior authorization rules.
3. Obtain and validate the SWO and any WOPD/face-to-face documentation.
4. Confirm medical-record support, item supplied, coding and units.
5. Deliver and retain compliant POD.
6. Submit to the correct DME MAC using required billing procedures.
7. Track acknowledgements, claim status, remittance and any additional documentation request.
8. Correct rejections or evaluate appeal options for denials.

## 6. Case study
A supplier has a signed order for a power mobility device but has not verified the current LCD criteria or the WOPD list. The order alone is insufficient. Staff must confirm the item-specific coverage and documentation requirements, the face-to-face/WOPD timing, any prior authorization rules, and POD requirements before treating the claim as ready.

## Assessment
1. Does a practitioner order alone guarantee Medicare payment? **No.**
2. When must an SWO generally be communicated? **Before claim submission.**
3. When must WOPD be received for an item on the Required List? **Before delivery.**
4. How long must POD generally be retained? **Seven years from date of service.**
5. May a supplier automatically ship a refill on a predetermined schedule? **No; affirmative confirmation is required.**

**Suggested pass score:** 80%.

## Official sources
- CMS, DMEPOS General Documentation Requirements: https://www.cms.gov/training-education/medicare-learning-networkr-mln/compliance/medicare-provider-compliance-tips/dmepos-general-documentation-requirements
- CMS, DMEPOS Order and Face-to-Face Requirements: https://www.cms.gov/data-research/monitoring-programs/medicare-fee-service-compliance-programs/medical-review-and-education/dmepos-order-requirements
- CMS, DMEPOS Refill Requirements: https://www.cms.gov/dmepos-refill-requirements
- DME MAC Standard Documentation Requirements (A55426): https://www.cms.gov/medicare-coverage-database/view/article.aspx?articleid=55426
- CMS Medicare Program Integrity Manual, Chapter 5: https://www.cms.gov/Regulations-and-Guidance/Guidance/Manuals/downloads/pim83c05.pdf
','draft',2,'US - Original Medicare Part B DMEPOS',
'2026-12-18','pending_human_review','2027-03-18'
from public.learning_courses c where c.course_code='C3'
on conflict (lesson_code) do update set title=excluded.title,summary=excluded.summary,
estimated_minutes=excluded.estimated_minutes,content_markdown=excluded.content_markdown,
status='draft',version=2,regulatory_verified_at=excluded.regulatory_verified_at,
regulatory_review_status='pending_human_review',next_review_due=excluded.next_review_due,updated_at=now();
insert into public.learning_assessments(lesson_id,title,passing_score,max_attempts,is_required,status)
select id,'Medicare DMEPOS Billing Fundamentals — Knowledge Check',80,3,true,'draft'
from public.learning_lessons where lesson_code='C3-L01'
on conflict (lesson_id) do update set title=excluded.title,passing_score=80,max_attempts=3,is_required=true,status='draft',updated_at=now();
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C3-L01-Q01',1,'Does a practitioner order alone guarantee Medicare payment?','single_choice','[{"key":"A","text":"Yes, in all cases"},{"key":"B","text":"No; coverage criteria and documentation also apply"},{"key":"C","text":"Only for rental equipment"},{"key":"D","text":"Only when submitted on paper"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id
where l.lesson_code='C3-L01'
on conflict (question_code) do update set question_text=excluded.question_text,options=excluded.options,points=1,status='draft';
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select q.id,jsonb_build_array('B'),'Correct answer: B. Refer to the lesson and official source register.'
from public.learning_questions q where q.question_code='C3-L01-Q01'
on conflict (question_id) do update set correct_option_keys=excluded.correct_option_keys,rationale=excluded.rationale,updated_at=now();
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C3-L01-Q02',2,'When must an SWO generally be communicated to the supplier?','single_choice','[{"key":"A","text":"After payment"},{"key":"B","text":"Before claim submission"},{"key":"C","text":"After the first rental month"},{"key":"D","text":"Only after an audit"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id
where l.lesson_code='C3-L01'
on conflict (question_code) do update set question_text=excluded.question_text,options=excluded.options,points=1,status='draft';
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select q.id,jsonb_build_array('B'),'Correct answer: B. Refer to the lesson and official source register.'
from public.learning_questions q where q.question_code='C3-L01-Q02'
on conflict (question_id) do update set correct_option_keys=excluded.correct_option_keys,rationale=excluded.rationale,updated_at=now();
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C3-L01-Q03',3,'For an item on the Required Face-to-Face Encounter and WOPD List, when must the order be communicated?','single_choice','[{"key":"A","text":"Before delivery"},{"key":"B","text":"Within 30 days after delivery"},{"key":"C","text":"Before payment posting"},{"key":"D","text":"At annual renewal"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id
where l.lesson_code='C3-L01'
on conflict (question_code) do update set question_text=excluded.question_text,options=excluded.options,points=1,status='draft';
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select q.id,jsonb_build_array('A'),'Correct answer: A. Refer to the lesson and official source register.'
from public.learning_questions q where q.question_code='C3-L01-Q03'
on conflict (question_id) do update set correct_option_keys=excluded.correct_option_keys,rationale=excluded.rationale,updated_at=now();
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C3-L01-Q04',4,'How long must proof of delivery generally be retained?','single_choice','[{"key":"A","text":"One year"},{"key":"B","text":"Three years"},{"key":"C","text":"Seven years from date of service"},{"key":"D","text":"Indefinitely for every item"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id
where l.lesson_code='C3-L01'
on conflict (question_code) do update set question_text=excluded.question_text,options=excluded.options,points=1,status='draft';
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select q.id,jsonb_build_array('C'),'Correct answer: C. Refer to the lesson and official source register.'
from public.learning_questions q where q.question_code='C3-L01-Q04'
on conflict (question_id) do update set correct_option_keys=excluded.correct_option_keys,rationale=excluded.rationale,updated_at=now();
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C3-L01-Q05',5,'May refill supplies be shipped automatically on a standing schedule without beneficiary confirmation?','single_choice','[{"key":"A","text":"Yes"},{"key":"B","text":"Only for recurring supplies"},{"key":"C","text":"No; affirmative confirmation is required"},{"key":"D","text":"Only if paid by Medicare"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id
where l.lesson_code='C3-L01'
on conflict (question_code) do update set question_text=excluded.question_text,options=excluded.options,points=1,status='draft';
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select q.id,jsonb_build_array('C'),'Correct answer: C. Refer to the lesson and official source register.'
from public.learning_questions q where q.question_code='C3-L01-Q05'
on conflict (question_id) do update set correct_option_keys=excluded.correct_option_keys,rationale=excluded.rationale,updated_at=now();
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,last_checked_at,verification_notes,is_current)
select id,'cms.gov — official reference','https://www.cms.gov/training-education/medicare-learning-networkr-mln/compliance/medicare-provider-compliance-tips/dmepos-general-documentation-requirements','official_guidance',
'US - Original Medicare Part B DMEPOS','2026-12-18',
'Reference carried forward from revised lesson; refresh live source and confirm exact policy/version before publication.',true
from public.learning_lessons l where l.lesson_code='C3-L01'
and not exists(select 1 from public.learning_lesson_sources s where s.lesson_id=l.id and s.source_url='https://www.cms.gov/training-education/medicare-learning-networkr-mln/compliance/medicare-provider-compliance-tips/dmepos-general-documentation-requirements');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,last_checked_at,verification_notes,is_current)
select id,'cms.gov — official reference','https://www.cms.gov/data-research/monitoring-programs/medicare-fee-service-compliance-programs/medical-review-and-education/dmepos-order-requirements','official_guidance',
'US - Original Medicare Part B DMEPOS','2026-12-18',
'Reference carried forward from revised lesson; refresh live source and confirm exact policy/version before publication.',true
from public.learning_lessons l where l.lesson_code='C3-L01'
and not exists(select 1 from public.learning_lesson_sources s where s.lesson_id=l.id and s.source_url='https://www.cms.gov/data-research/monitoring-programs/medicare-fee-service-compliance-programs/medical-review-and-education/dmepos-order-requirements');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,last_checked_at,verification_notes,is_current)
select id,'cms.gov — official reference','https://www.cms.gov/dmepos-refill-requirements','official_guidance',
'US - Original Medicare Part B DMEPOS','2026-12-18',
'Reference carried forward from revised lesson; refresh live source and confirm exact policy/version before publication.',true
from public.learning_lessons l where l.lesson_code='C3-L01'
and not exists(select 1 from public.learning_lesson_sources s where s.lesson_id=l.id and s.source_url='https://www.cms.gov/dmepos-refill-requirements');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,last_checked_at,verification_notes,is_current)
select id,'cms.gov — official reference','https://www.cms.gov/medicare-coverage-database/view/article.aspx?articleid=55426','official_guidance',
'US - Original Medicare Part B DMEPOS','2026-12-18',
'Reference carried forward from revised lesson; refresh live source and confirm exact policy/version before publication.',true
from public.learning_lessons l where l.lesson_code='C3-L01'
and not exists(select 1 from public.learning_lesson_sources s where s.lesson_id=l.id and s.source_url='https://www.cms.gov/medicare-coverage-database/view/article.aspx?articleid=55426');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,last_checked_at,verification_notes,is_current)
select id,'cms.gov — official reference','https://www.cms.gov/Regulations-and-Guidance/Guidance/Manuals/downloads/pim83c05.pdf','official_guidance',
'US - Original Medicare Part B DMEPOS','2026-12-18',
'Reference carried forward from revised lesson; refresh live source and confirm exact policy/version before publication.',true
from public.learning_lessons l where l.lesson_code='C3-L01'
and not exists(select 1 from public.learning_lesson_sources s where s.lesson_id=l.id and s.source_url='https://www.cms.gov/Regulations-and-Guidance/Guidance/Manuals/downloads/pim83c05.pdf');
insert into public.learning_lessons
(course_id,lesson_code,slug,title,summary,sequence_no,estimated_minutes,content_markdown,status,version,jurisdiction,regulatory_verified_at,regulatory_review_status,next_review_due)
select c.id,'C3-L02','hcpcs-modifiers-units','HCPCS Coding, Modifiers and Billing Units',
'Revised Course 3 manuscript; source-checked with final human compliance approval pending.',
2,35,'# C3-L02 — HCPCS Coding, Modifiers and Billing Units
**Version:** 2.0 — regulatory correction  
**Reviewed:** 2026-12-18  
**Jurisdiction:** Original Medicare Part B DMEPOS; code-specific DME MAC policies apply  
**Status:** Revised draft; final human compliance approval required

## Learning objectives
Explain HCPCS levels; select codes using current descriptors and coverage policy; understand common DMEPOS modifiers; and validate billing units.

## 1. HCPCS structure
HCPCS Level I consists of CPT codes maintained by the American Medical Association. HCPCS Level II codes are maintained by CMS and generally identify products, supplies, equipment and services not represented by CPT. A code''s existence does not establish Medicare coverage, medical necessity, or payment eligibility.

Use the HCPCS file effective for the date of service, including applicable quarterly updates. Confirm the complete descriptor, code status, units, payment category, coverage policy, prior authorization status, and DME MAC coding instructions. Do not select a code solely from its first letter or a broad category description.

## 2. Modifier principles
Modifiers communicate facts about the item, transaction, beneficiary election, or coverage/documentation status. Their use is code- and policy-dependent. Never append a modifier simply because it is common for a product family.

Examples that may be relevant in DMEPOS billing include:
- **NU:** New equipment.
- **RR:** Rental.
- **UE:** Used durable medical equipment.
- **KH/KI/KJ:** Certain rental-period reporting rules; exact applicability depends on item and instructions.
- **BP/BR/BU:** Beneficiary purchase/rental election status in applicable circumstances.
- **KX:** Use only when the applicable LCD/policy article instructs it and all specified coverage criteria are met, with supporting evidence retained.
- **GA:** Expected medical-necessity denial where a valid, required ABN has been issued and retained.
- **GZ:** Expected medical-necessity denial where no valid ABN was obtained.

These are examples, not a universal modifier set. Verify current CMS manual instructions, the specific LCD and policy article, and the DME MAC''s current billing article before claim submission. Other modifiers (including GX/GY) have distinct meanings and should be taught only with their applicable circumstances.

## 3. Units of service
Units are determined by the HCPCS descriptor and applicable billing instructions. One physical item does not always equal one unit. Some codes are billed per month, per item, per set, per supply quantity, or another defined unit. Review code-specific maximum quantities, frequency limits, rental month sequencing, and medically necessary quantities.

## 4. Coding validation workflow
1. Match the item actually furnished to the current HCPCS descriptor.
2. Confirm code effective date and whether it is active.
3. Read the applicable LCD and policy article, including coding guidelines.
4. Check modifier instructions and required documentation.
5. Confirm unit definition, quantity limits and frequency rules.
6. Check prior authorization and fee schedule/payment category.
7. Retain evidence supporting code and modifier selection.

## 5. Case study
A supplier furnishes new equipment and assumes NU is always required. The correct action is to check the code-specific CMS/DME MAC instructions and applicable payment method. Apply NU only when the instructions call for it.

## Assessment
1. Does a valid HCPCS code automatically mean an item is covered? **No.**
2. Who maintains HCPCS Level II? **CMS.**
3. Is KX a generic “criteria met” modifier for every DMEPOS claim? **No; use only when the applicable policy instructs it.**
4. What determines billing units? **The HCPCS descriptor and applicable billing instructions.**
5. What must support a modifier? **The facts and documentation required by the applicable code/policy.**

**Suggested pass score:** 80%.

## Official sources
- CMS HCPCS: https://www.cms.gov/medicare/coding-billing/healthcare-common-procedure-system
- CMS Medicare Claims Processing Manual, Chapter 20: https://www.cms.gov/regulations-and-guidance/guidance/manuals/downloads/clm104c20.pdf
- CMS Medicare Coverage Database (LCDs and policy articles): https://www.cms.gov/medicare-coverage-database/
- Example DME MAC policy article modifier instructions: https://www.cms.gov/medicare-coverage-database/view/article.aspx?articleId=52490
','draft',2,'US - Original Medicare Part B DMEPOS',
'2026-12-18','pending_human_review','2027-03-18'
from public.learning_courses c where c.course_code='C3'
on conflict (lesson_code) do update set title=excluded.title,summary=excluded.summary,
estimated_minutes=excluded.estimated_minutes,content_markdown=excluded.content_markdown,
status='draft',version=2,regulatory_verified_at=excluded.regulatory_verified_at,
regulatory_review_status='pending_human_review',next_review_due=excluded.next_review_due,updated_at=now();
insert into public.learning_assessments(lesson_id,title,passing_score,max_attempts,is_required,status)
select id,'HCPCS Coding, Modifiers and Billing Units — Knowledge Check',80,3,true,'draft'
from public.learning_lessons where lesson_code='C3-L02'
on conflict (lesson_id) do update set title=excluded.title,passing_score=80,max_attempts=3,is_required=true,status='draft',updated_at=now();
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C3-L02-Q01',1,'Does the existence of a HCPCS code automatically establish Medicare coverage?','single_choice','[{"key":"A","text":"Yes"},{"key":"B","text":"No"},{"key":"C","text":"Only for Level II codes"},{"key":"D","text":"Only for rental items"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id
where l.lesson_code='C3-L02'
on conflict (question_code) do update set question_text=excluded.question_text,options=excluded.options,points=1,status='draft';
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select q.id,jsonb_build_array('B'),'Correct answer: B. Refer to the lesson and official source register.'
from public.learning_questions q where q.question_code='C3-L02-Q01'
on conflict (question_id) do update set correct_option_keys=excluded.correct_option_keys,rationale=excluded.rationale,updated_at=now();
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C3-L02-Q02',2,'Who maintains HCPCS Level II codes?','single_choice','[{"key":"A","text":"AMA"},{"key":"B","text":"CMS"},{"key":"C","text":"DME MACs individually"},{"key":"D","text":"Clearinghouses"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id
where l.lesson_code='C3-L02'
on conflict (question_code) do update set question_text=excluded.question_text,options=excluded.options,points=1,status='draft';
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select q.id,jsonb_build_array('B'),'Correct answer: B. Refer to the lesson and official source register.'
from public.learning_questions q where q.question_code='C3-L02-Q02'
on conflict (question_id) do update set correct_option_keys=excluded.correct_option_keys,rationale=excluded.rationale,updated_at=now();
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C3-L02-Q03',3,'Is KX a universal modifier meaning criteria are met on every DMEPOS claim?','single_choice','[{"key":"A","text":"Yes"},{"key":"B","text":"No; use only when the applicable policy instructs it"},{"key":"C","text":"Only for new equipment"},{"key":"D","text":"Only for oxygen"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id
where l.lesson_code='C3-L02'
on conflict (question_code) do update set question_text=excluded.question_text,options=excluded.options,points=1,status='draft';
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select q.id,jsonb_build_array('B'),'Correct answer: B. Refer to the lesson and official source register.'
from public.learning_questions q where q.question_code='C3-L02-Q03'
on conflict (question_id) do update set correct_option_keys=excluded.correct_option_keys,rationale=excluded.rationale,updated_at=now();
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C3-L02-Q04',4,'What determines the billing unit for a HCPCS code?','single_choice','[{"key":"A","text":"The supplier''s preferred quantity"},{"key":"B","text":"The HCPCS descriptor and applicable billing instructions"},{"key":"C","text":"The number of boxes shipped only"},{"key":"D","text":"The beneficiary''s plan name"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id
where l.lesson_code='C3-L02'
on conflict (question_code) do update set question_text=excluded.question_text,options=excluded.options,points=1,status='draft';
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select q.id,jsonb_build_array('B'),'Correct answer: B. Refer to the lesson and official source register.'
from public.learning_questions q where q.question_code='C3-L02-Q04'
on conflict (question_id) do update set correct_option_keys=excluded.correct_option_keys,rationale=excluded.rationale,updated_at=now();
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C3-L02-Q05',5,'When should a modifier be applied?','single_choice','[{"key":"A","text":"Whenever it increases payment"},{"key":"B","text":"Whenever a competitor uses it"},{"key":"C","text":"When the applicable code/policy instructions require or allow it and facts support it"},{"key":"D","text":"On every DME claim"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id
where l.lesson_code='C3-L02'
on conflict (question_code) do update set question_text=excluded.question_text,options=excluded.options,points=1,status='draft';
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select q.id,jsonb_build_array('C'),'Correct answer: C. Refer to the lesson and official source register.'
from public.learning_questions q where q.question_code='C3-L02-Q05'
on conflict (question_id) do update set correct_option_keys=excluded.correct_option_keys,rationale=excluded.rationale,updated_at=now();
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,last_checked_at,verification_notes,is_current)
select id,'cms.gov — official reference','https://www.cms.gov/medicare/coding-billing/healthcare-common-procedure-system','official_guidance',
'US - Original Medicare Part B DMEPOS','2026-12-18',
'Reference carried forward from revised lesson; refresh live source and confirm exact policy/version before publication.',true
from public.learning_lessons l where l.lesson_code='C3-L02'
and not exists(select 1 from public.learning_lesson_sources s where s.lesson_id=l.id and s.source_url='https://www.cms.gov/medicare/coding-billing/healthcare-common-procedure-system');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,last_checked_at,verification_notes,is_current)
select id,'cms.gov — official reference','https://www.cms.gov/regulations-and-guidance/guidance/manuals/downloads/clm104c20.pdf','official_guidance',
'US - Original Medicare Part B DMEPOS','2026-12-18',
'Reference carried forward from revised lesson; refresh live source and confirm exact policy/version before publication.',true
from public.learning_lessons l where l.lesson_code='C3-L02'
and not exists(select 1 from public.learning_lesson_sources s where s.lesson_id=l.id and s.source_url='https://www.cms.gov/regulations-and-guidance/guidance/manuals/downloads/clm104c20.pdf');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,last_checked_at,verification_notes,is_current)
select id,'cms.gov — official reference','https://www.cms.gov/medicare-coverage-database/','official_guidance',
'US - Original Medicare Part B DMEPOS','2026-12-18',
'Reference carried forward from revised lesson; refresh live source and confirm exact policy/version before publication.',true
from public.learning_lessons l where l.lesson_code='C3-L02'
and not exists(select 1 from public.learning_lesson_sources s where s.lesson_id=l.id and s.source_url='https://www.cms.gov/medicare-coverage-database/');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,last_checked_at,verification_notes,is_current)
select id,'cms.gov — official reference','https://www.cms.gov/medicare-coverage-database/view/article.aspx?articleId=52490','official_guidance',
'US - Original Medicare Part B DMEPOS','2026-12-18',
'Reference carried forward from revised lesson; refresh live source and confirm exact policy/version before publication.',true
from public.learning_lessons l where l.lesson_code='C3-L02'
and not exists(select 1 from public.learning_lesson_sources s where s.lesson_id=l.id and s.source_url='https://www.cms.gov/medicare-coverage-database/view/article.aspx?articleId=52490');
insert into public.learning_lessons
(course_id,lesson_code,slug,title,summary,sequence_no,estimated_minutes,content_markdown,status,version,jurisdiction,regulatory_verified_at,regulatory_review_status,next_review_due)
select c.id,'C3-L03','claims-submission-edi','Medicare Claims Submission and Electronic Billing',
'Revised Course 3 manuscript; source-checked with final human compliance approval pending.',
3,35,'# C3-L03 — Medicare Claims Submission and Electronic Billing
**Version:** 2.0 — regulatory correction  
**Reviewed:** 2026-12-18  
**Jurisdiction:** Original Medicare Part B DMEPOS  
**Status:** Revised draft; final human compliance approval required

## Learning objectives
Differentiate paper and electronic professional claims; understand EDI enrollment and transaction responses; identify DME MAC jurisdiction; and track claims through adjudication.

## 1. Claim formats
- **CMS-1500:** Standard paper professional claim form.
- **ASC X12 837P:** Electronic professional healthcare claim transaction.

Medicare claims are generally required to be submitted electronically under the Administrative Simplification Compliance Act (ASCA), unless the supplier qualifies for an exception or waiver. Paper CMS-1500 is not a routine alternative. Suppliers must check the current ASCA exception criteria and retain support for any exception used.

## 2. EDI arrangements
Suppliers must complete applicable Medicare EDI enrollment and use compliant systems and approved connectivity. Claims may be transmitted directly or through a billing service/clearinghouse or the DME MAC''s designated electronic pathway. Outsourcing transmission does not transfer the supplier''s responsibility for accurate, complete and compliant claims.

For DME MAC claims, consult the Common Electronic Data Interchange (CEDI) resources and the assigned DME MAC''s current instructions. Do not describe CEDI as a generic clearinghouse.

## 3. DME MAC jurisdiction
Most DMEPOS claims are submitted to the DME MAC serving the geographic area where the beneficiary permanently resides. The beneficiary''s permanent address is the jurisdiction rule; ZIP code tools may help identify the applicable contractor but are not the legal definition. Certain special categories of items may have different billing instructions, so verify the CMS jurisdiction guidance.

## 4. Claim and transaction responses
Electronic claim submission involves different acknowledgement and adjudication stages:
- **TA1:** Interchange-level acknowledgement.
- **999:** Functional/implementation acknowledgement.
- **277CA:** Claim acknowledgement reporting claim-level acceptance or rejection at the front end.
- **276/277:** Claim status inquiry and response.
- **835:** Electronic remittance advice.

A successful transmission, TA1, or 999 does not establish that an individual claim has passed all claim edits, been adjudicated, or been paid. Track the 277CA and later claim status/remittance information. Correct front-end rejections and monitor claims to final adjudication.

## 5. Pre-submission checklist
Confirm beneficiary and supplier identifiers, date(s) of service, place of service where applicable, HCPCS code, modifiers, units, charge, ordering practitioner details, documentation requirements, prior authorization when applicable, and correct DME MAC destination.

## 6. Case study
A billing service receives a successful 999 but the 277CA later reports a claim-level rejection. The supplier must correct the claim-level error and resubmit; the 999 alone is not proof of claim acceptance or payment.

## Assessment
1. What is the electronic professional claim transaction? **837P.**
2. What is CMS-1500? **Paper professional claim form.**
3. Does a 999 guarantee adjudication/payment? **No.**
4. What determines most DMEPOS claim jurisdiction? **Beneficiary''s permanent residence.**
5. Does a clearinghouse remove supplier responsibility? **No.**

**Suggested pass score:** 80%.

## Official sources
- CMS Medicare Billing: CMS-1500 and 837P: https://www.cms.gov/files/document/mln006976-medicare-billing-cms-1500-837p.pdf
- CMS ASCA / Electronic Billing: https://www.cms.gov/medicare/coding-billing/electronic-billing
- CMS Medicare Claims Processing Manual, Chapter 24: https://www.cms.gov/regulations-and-guidance/guidance/manuals/downloads/clm104c24.pdf
- CMS Medicare Claims Processing Manual, Chapter 1, DMEPOS jurisdiction: https://www.cms.gov/regulations-and-guidance/guidance/manuals/downloads/clm104C01.pdf
- CEDI: https://www.dmeposcedi.com/
','draft',2,'US - Original Medicare Part B DMEPOS',
'2026-12-18','pending_human_review','2027-03-18'
from public.learning_courses c where c.course_code='C3'
on conflict (lesson_code) do update set title=excluded.title,summary=excluded.summary,
estimated_minutes=excluded.estimated_minutes,content_markdown=excluded.content_markdown,
status='draft',version=2,regulatory_verified_at=excluded.regulatory_verified_at,
regulatory_review_status='pending_human_review',next_review_due=excluded.next_review_due,updated_at=now();
insert into public.learning_assessments(lesson_id,title,passing_score,max_attempts,is_required,status)
select id,'Medicare Claims Submission and Electronic Billing — Knowledge Check',80,3,true,'draft'
from public.learning_lessons where lesson_code='C3-L03'
on conflict (lesson_id) do update set title=excluded.title,passing_score=80,max_attempts=3,is_required=true,status='draft',updated_at=now();
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C3-L03-Q01',1,'Which transaction is the electronic professional healthcare claim?','single_choice','[{"key":"A","text":"835"},{"key":"B","text":"837P"},{"key":"C","text":"270"},{"key":"D","text":"999"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id
where l.lesson_code='C3-L03'
on conflict (question_code) do update set question_text=excluded.question_text,options=excluded.options,points=1,status='draft';
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select q.id,jsonb_build_array('B'),'Correct answer: B. Refer to the lesson and official source register.'
from public.learning_questions q where q.question_code='C3-L03-Q01'
on conflict (question_id) do update set correct_option_keys=excluded.correct_option_keys,rationale=excluded.rationale,updated_at=now();
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C3-L03-Q02',2,'What is CMS-1500?','single_choice','[{"key":"A","text":"Electronic remittance advice"},{"key":"B","text":"Paper professional claim form"},{"key":"C","text":"Eligibility response"},{"key":"D","text":"Supplier enrollment form"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id
where l.lesson_code='C3-L03'
on conflict (question_code) do update set question_text=excluded.question_text,options=excluded.options,points=1,status='draft';
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select q.id,jsonb_build_array('B'),'Correct answer: B. Refer to the lesson and official source register.'
from public.learning_questions q where q.question_code='C3-L03-Q02'
on conflict (question_id) do update set correct_option_keys=excluded.correct_option_keys,rationale=excluded.rationale,updated_at=now();
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C3-L03-Q03',3,'Does a 999 acknowledgement guarantee claim adjudication or payment?','single_choice','[{"key":"A","text":"Yes"},{"key":"B","text":"No"},{"key":"C","text":"Only for DME rentals"},{"key":"D","text":"Only for clean claims"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id
where l.lesson_code='C3-L03'
on conflict (question_code) do update set question_text=excluded.question_text,options=excluded.options,points=1,status='draft';
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select q.id,jsonb_build_array('B'),'Correct answer: B. Refer to the lesson and official source register.'
from public.learning_questions q where q.question_code='C3-L03-Q03'
on conflict (question_id) do update set correct_option_keys=excluded.correct_option_keys,rationale=excluded.rationale,updated_at=now();
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C3-L03-Q04',4,'What generally determines the DME MAC jurisdiction for most DMEPOS claims?','single_choice','[{"key":"A","text":"Supplier headquarters"},{"key":"B","text":"Beneficiary''s permanent residence"},{"key":"C","text":"Clearinghouse location"},{"key":"D","text":"Ordering practitioner''s office"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id
where l.lesson_code='C3-L03'
on conflict (question_code) do update set question_text=excluded.question_text,options=excluded.options,points=1,status='draft';
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select q.id,jsonb_build_array('B'),'Correct answer: B. Refer to the lesson and official source register.'
from public.learning_questions q where q.question_code='C3-L03-Q04'
on conflict (question_id) do update set correct_option_keys=excluded.correct_option_keys,rationale=excluded.rationale,updated_at=now();
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C3-L03-Q05',5,'Does using a billing service or clearinghouse remove the supplier''s responsibility for claim accuracy?','single_choice','[{"key":"A","text":"Yes"},{"key":"B","text":"No"},{"key":"C","text":"Only if enrolled in EDI"},{"key":"D","text":"Only for electronic claims"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id
where l.lesson_code='C3-L03'
on conflict (question_code) do update set question_text=excluded.question_text,options=excluded.options,points=1,status='draft';
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select q.id,jsonb_build_array('B'),'Correct answer: B. Refer to the lesson and official source register.'
from public.learning_questions q where q.question_code='C3-L03-Q05'
on conflict (question_id) do update set correct_option_keys=excluded.correct_option_keys,rationale=excluded.rationale,updated_at=now();
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,last_checked_at,verification_notes,is_current)
select id,'cms.gov — official reference','https://www.cms.gov/files/document/mln006976-medicare-billing-cms-1500-837p.pdf','official_guidance',
'US - Original Medicare Part B DMEPOS','2026-12-18',
'Reference carried forward from revised lesson; refresh live source and confirm exact policy/version before publication.',true
from public.learning_lessons l where l.lesson_code='C3-L03'
and not exists(select 1 from public.learning_lesson_sources s where s.lesson_id=l.id and s.source_url='https://www.cms.gov/files/document/mln006976-medicare-billing-cms-1500-837p.pdf');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,last_checked_at,verification_notes,is_current)
select id,'cms.gov — official reference','https://www.cms.gov/medicare/coding-billing/electronic-billing','official_guidance',
'US - Original Medicare Part B DMEPOS','2026-12-18',
'Reference carried forward from revised lesson; refresh live source and confirm exact policy/version before publication.',true
from public.learning_lessons l where l.lesson_code='C3-L03'
and not exists(select 1 from public.learning_lesson_sources s where s.lesson_id=l.id and s.source_url='https://www.cms.gov/medicare/coding-billing/electronic-billing');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,last_checked_at,verification_notes,is_current)
select id,'cms.gov — official reference','https://www.cms.gov/regulations-and-guidance/guidance/manuals/downloads/clm104c24.pdf','official_guidance',
'US - Original Medicare Part B DMEPOS','2026-12-18',
'Reference carried forward from revised lesson; refresh live source and confirm exact policy/version before publication.',true
from public.learning_lessons l where l.lesson_code='C3-L03'
and not exists(select 1 from public.learning_lesson_sources s where s.lesson_id=l.id and s.source_url='https://www.cms.gov/regulations-and-guidance/guidance/manuals/downloads/clm104c24.pdf');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,last_checked_at,verification_notes,is_current)
select id,'cms.gov — official reference','https://www.cms.gov/regulations-and-guidance/guidance/manuals/downloads/clm104C01.pdf','official_guidance',
'US - Original Medicare Part B DMEPOS','2026-12-18',
'Reference carried forward from revised lesson; refresh live source and confirm exact policy/version before publication.',true
from public.learning_lessons l where l.lesson_code='C3-L03'
and not exists(select 1 from public.learning_lesson_sources s where s.lesson_id=l.id and s.source_url='https://www.cms.gov/regulations-and-guidance/guidance/manuals/downloads/clm104C01.pdf');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,last_checked_at,verification_notes,is_current)
select id,'dmeposcedi.com — official reference','https://www.dmeposcedi.com/','mac_guidance',
'US - Original Medicare Part B DMEPOS','2026-12-18',
'Reference carried forward from revised lesson; refresh live source and confirm exact policy/version before publication.',true
from public.learning_lessons l where l.lesson_code='C3-L03'
and not exists(select 1 from public.learning_lesson_sources s where s.lesson_id=l.id and s.source_url='https://www.dmeposcedi.com/');
insert into public.learning_lessons
(course_id,lesson_code,slug,title,summary,sequence_no,estimated_minutes,content_markdown,status,version,jurisdiction,regulatory_verified_at,regulatory_review_status,next_review_due)
select c.id,'C3-L04','denials-appeals','Medicare Claim Denials, Appeals and Reimbursement Management',
'Revised Course 3 manuscript; source-checked with final human compliance approval pending.',
4,40,'# C3-L04 — Medicare Claim Denials, Appeals and Reimbursement Management
**Version:** 2.0 — regulatory correction  
**Reviewed:** 2026-12-18  
**Jurisdiction:** Original Medicare Part A/B fee-for-service appeals; DMEPOS claim rules  
**Status:** Revised draft; final human compliance approval required

## Learning objectives
Interpret remittance adjustments; distinguish rejection, denial and underpayment; identify appeal levels and deadlines; and manage denials without improper beneficiary billing.

## 1. Rejection, denial and adjustment
A front-end rejection means a transaction or claim did not pass an applicable submission/edit requirement and generally must be corrected and resubmitted. A denial is an adjudicated adverse claim determination. An adjustment may reduce or otherwise change the payment without necessarily representing a full denial. Always read the remittance advice and the associated notice.

## 2. Remittance advice codes
- **Group Code:** Categorizes financial responsibility (for example, CO, PR, OA).
- **CARC:** Explains the reason for an adjustment.
- **RARC:** Adds supplemental explanation.

Do not treat these code types as interchangeable. Review the full remittance and current code descriptions.

Beneficiary liability is not automatic. Before billing a beneficiary, apply assignment rules, ABN requirements, noncovered-service rules, and Medicare beneficiary protections. A denial does not itself authorize balance billing.

## 3. Reopening and appeal
A reopening is an administrative action to correct or revisit a determination under specified reopening rules. It is not a substitute for an appeal of a substantive coverage decision. Follow current CMS reopening grounds and time limits.

Original Medicare Part A/B appeal levels and general filing periods:
1. **Redetermination by the MAC:** within 120 days after receipt of the initial determination.
2. **Reconsideration by a QIC:** within 180 days after receipt of the redetermination.
3. **ALJ hearing/OMHA:** within 60 days after receipt of the reconsideration decision; amount-in-controversy threshold applies.
4. **Medicare Appeals Council:** within 60 days after receipt of the ALJ decision.
5. **Federal District Court:** within 60 days after receipt of the Appeals Council decision; amount-in-controversy threshold applies.

Receipt presumptions, good-cause extensions, escalation rights, proper filing addresses/forms, and other procedural rules apply. Always use the appeal notice and current CMS instructions to calculate the deadline.

**Amount in controversy:** CMS states for CY 2027 the ALJ threshold remains $200 and the Federal District Court threshold is $2,000. These thresholds are updated; verify the year applicable to the filing date.

An untimely filing denial is not an initial determination and is not appealable through the ordinary Medicare claims appeal process.

## 4. Prior authorization
A prior authorization decision is not the same as a claim adjudication. Do not represent a non-affirmative prior authorization response as an ordinary claim denial with the same appeal rights. Explain that claim-level appeal rights generally arise after an actual claim determination, subject to the applicable program rules.

## 5. Denial workflow
1. Identify the claim and remittance/notice.
2. Read Group Code, CARC, RARC and claim-level explanation.
3. Identify whether it is a front-end rejection, adjudicated denial, adjustment or untimely filing.
4. Review current LCD/NCD, policy article, documentation and coding.
5. Decide whether correction/resubmission, reopening, or appeal is the appropriate route.
6. Calendar the deadline and preserve proof of filing.
7. Submit relevant evidence and track the outcome.
8. Record root cause and preventive action.

## 6. Case study
A claim is denied for insufficient medical-necessity documentation. Staff should compare the record against the applicable LCD and policy article, determine whether supporting contemporaneous records exist, and select the correct procedural route. Staff must never create, backdate or alter records to support a claim.

## Assessment
1. What does a CARC explain? **Reason for an adjustment.**
2. What is the first formal appeal level? **MAC redetermination.**
3. General redetermination deadline? **120 days from receipt of initial determination.**
4. Is a prior authorization response identical to an adjudicated claim denial? **No.**
5. Can every denied amount be billed to the beneficiary? **No.**

**Suggested pass score:** 80%.

## Official sources
- CMS Original Medicare Appeals: https://www.cms.gov/medicare/appeals-grievances/fee-for-service
- CMS Medicare Claims Processing Manual, Chapter 29: https://www.cms.gov/Regulations-and-Guidance/Guidance/Manuals/downloads/clm104c29.pdf
- CMS 2027 judicial review threshold: https://www.cms.gov/medicare/appeals-grievances/fee-for-service/fifth-level-appeal
- CMS 2027 ALJ threshold: https://www.cms.gov/medicare/appeals-grievances/fee-for-service/third-level-appeal
- CMS Remittance Advice: https://www.cms.gov/medicare/coding-billing/electronic-billing/health-care-payment-remittance-advice
- CMS Medicare Claims Processing Manual, Chapter 1, timely filing: https://www.cms.gov/regulations-and-guidance/guidance/manuals/downloads/clm104C01.pdf
','draft',2,'US - Original Medicare Part B DMEPOS',
'2026-12-18','pending_human_review','2027-03-18'
from public.learning_courses c where c.course_code='C3'
on conflict (lesson_code) do update set title=excluded.title,summary=excluded.summary,
estimated_minutes=excluded.estimated_minutes,content_markdown=excluded.content_markdown,
status='draft',version=2,regulatory_verified_at=excluded.regulatory_verified_at,
regulatory_review_status='pending_human_review',next_review_due=excluded.next_review_due,updated_at=now();
insert into public.learning_assessments(lesson_id,title,passing_score,max_attempts,is_required,status)
select id,'Medicare Claim Denials, Appeals and Reimbursement Management — Knowledge Check',80,3,true,'draft'
from public.learning_lessons where lesson_code='C3-L04'
on conflict (lesson_id) do update set title=excluded.title,passing_score=80,max_attempts=3,is_required=true,status='draft',updated_at=now();
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C3-L04-Q01',1,'What does a CARC explain?','single_choice','[{"key":"A","text":"Reason for a claim adjustment"},{"key":"B","text":"Beneficiary eligibility"},{"key":"C","text":"Supplier accreditation"},{"key":"D","text":"HCPCS descriptor"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id
where l.lesson_code='C3-L04'
on conflict (question_code) do update set question_text=excluded.question_text,options=excluded.options,points=1,status='draft';
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select q.id,jsonb_build_array('A'),'Correct answer: A. Refer to the lesson and official source register.'
from public.learning_questions q where q.question_code='C3-L04-Q01'
on conflict (question_id) do update set correct_option_keys=excluded.correct_option_keys,rationale=excluded.rationale,updated_at=now();
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C3-L04-Q02',2,'What is the first formal level of Original Medicare claim appeal?','single_choice','[{"key":"A","text":"QIC reconsideration"},{"key":"B","text":"MAC redetermination"},{"key":"C","text":"ALJ hearing"},{"key":"D","text":"Federal court"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id
where l.lesson_code='C3-L04'
on conflict (question_code) do update set question_text=excluded.question_text,options=excluded.options,points=1,status='draft';
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select q.id,jsonb_build_array('B'),'Correct answer: B. Refer to the lesson and official source register.'
from public.learning_questions q where q.question_code='C3-L04-Q02'
on conflict (question_id) do update set correct_option_keys=excluded.correct_option_keys,rationale=excluded.rationale,updated_at=now();
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C3-L04-Q03',3,'What is the general redetermination filing period?','single_choice','[{"key":"A","text":"30 days"},{"key":"B","text":"60 days"},{"key":"C","text":"120 days from receipt of initial determination"},{"key":"D","text":"One calendar year"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id
where l.lesson_code='C3-L04'
on conflict (question_code) do update set question_text=excluded.question_text,options=excluded.options,points=1,status='draft';
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select q.id,jsonb_build_array('C'),'Correct answer: C. Refer to the lesson and official source register.'
from public.learning_questions q where q.question_code='C3-L04-Q03'
on conflict (question_id) do update set correct_option_keys=excluded.correct_option_keys,rationale=excluded.rationale,updated_at=now();
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C3-L04-Q04',4,'Is a non-affirmative prior authorization response the same as an adjudicated claim denial?','single_choice','[{"key":"A","text":"Yes"},{"key":"B","text":"No"},{"key":"C","text":"Only for power mobility devices"},{"key":"D","text":"Only after delivery"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id
where l.lesson_code='C3-L04'
on conflict (question_code) do update set question_text=excluded.question_text,options=excluded.options,points=1,status='draft';
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select q.id,jsonb_build_array('B'),'Correct answer: B. Refer to the lesson and official source register.'
from public.learning_questions q where q.question_code='C3-L04-Q04'
on conflict (question_id) do update set correct_option_keys=excluded.correct_option_keys,rationale=excluded.rationale,updated_at=now();
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C3-L04-Q05',5,'Can every denied amount automatically be billed to the beneficiary?','single_choice','[{"key":"A","text":"Yes"},{"key":"B","text":"No; assignment, ABN and beneficiary protections apply"},{"key":"C","text":"Only if the claim was electronic"},{"key":"D","text":"Only after an appeal"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id
where l.lesson_code='C3-L04'
on conflict (question_code) do update set question_text=excluded.question_text,options=excluded.options,points=1,status='draft';
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select q.id,jsonb_build_array('B'),'Correct answer: B. Refer to the lesson and official source register.'
from public.learning_questions q where q.question_code='C3-L04-Q05'
on conflict (question_id) do update set correct_option_keys=excluded.correct_option_keys,rationale=excluded.rationale,updated_at=now();
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,last_checked_at,verification_notes,is_current)
select id,'cms.gov — official reference','https://www.cms.gov/medicare/appeals-grievances/fee-for-service','official_guidance',
'US - Original Medicare Part B DMEPOS','2026-12-18',
'Reference carried forward from revised lesson; refresh live source and confirm exact policy/version before publication.',true
from public.learning_lessons l where l.lesson_code='C3-L04'
and not exists(select 1 from public.learning_lesson_sources s where s.lesson_id=l.id and s.source_url='https://www.cms.gov/medicare/appeals-grievances/fee-for-service');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,last_checked_at,verification_notes,is_current)
select id,'cms.gov — official reference','https://www.cms.gov/Regulations-and-Guidance/Guidance/Manuals/downloads/clm104c29.pdf','official_guidance',
'US - Original Medicare Part B DMEPOS','2026-12-18',
'Reference carried forward from revised lesson; refresh live source and confirm exact policy/version before publication.',true
from public.learning_lessons l where l.lesson_code='C3-L04'
and not exists(select 1 from public.learning_lesson_sources s where s.lesson_id=l.id and s.source_url='https://www.cms.gov/Regulations-and-Guidance/Guidance/Manuals/downloads/clm104c29.pdf');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,last_checked_at,verification_notes,is_current)
select id,'cms.gov — official reference','https://www.cms.gov/medicare/appeals-grievances/fee-for-service/fifth-level-appeal','official_guidance',
'US - Original Medicare Part B DMEPOS','2026-12-18',
'Reference carried forward from revised lesson; refresh live source and confirm exact policy/version before publication.',true
from public.learning_lessons l where l.lesson_code='C3-L04'
and not exists(select 1 from public.learning_lesson_sources s where s.lesson_id=l.id and s.source_url='https://www.cms.gov/medicare/appeals-grievances/fee-for-service/fifth-level-appeal');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,last_checked_at,verification_notes,is_current)
select id,'cms.gov — official reference','https://www.cms.gov/medicare/appeals-grievances/fee-for-service/third-level-appeal','official_guidance',
'US - Original Medicare Part B DMEPOS','2026-12-18',
'Reference carried forward from revised lesson; refresh live source and confirm exact policy/version before publication.',true
from public.learning_lessons l where l.lesson_code='C3-L04'
and not exists(select 1 from public.learning_lesson_sources s where s.lesson_id=l.id and s.source_url='https://www.cms.gov/medicare/appeals-grievances/fee-for-service/third-level-appeal');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,last_checked_at,verification_notes,is_current)
select id,'cms.gov — official reference','https://www.cms.gov/medicare/coding-billing/electronic-billing/health-care-payment-remittance-advice','official_guidance',
'US - Original Medicare Part B DMEPOS','2026-12-18',
'Reference carried forward from revised lesson; refresh live source and confirm exact policy/version before publication.',true
from public.learning_lessons l where l.lesson_code='C3-L04'
and not exists(select 1 from public.learning_lesson_sources s where s.lesson_id=l.id and s.source_url='https://www.cms.gov/medicare/coding-billing/electronic-billing/health-care-payment-remittance-advice');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,last_checked_at,verification_notes,is_current)
select id,'cms.gov — official reference','https://www.cms.gov/regulations-and-guidance/guidance/manuals/downloads/clm104C01.pdf','official_guidance',
'US - Original Medicare Part B DMEPOS','2026-12-18',
'Reference carried forward from revised lesson; refresh live source and confirm exact policy/version before publication.',true
from public.learning_lessons l where l.lesson_code='C3-L04'
and not exists(select 1 from public.learning_lesson_sources s where s.lesson_id=l.id and s.source_url='https://www.cms.gov/regulations-and-guidance/guidance/manuals/downloads/clm104C01.pdf');
insert into public.learning_lessons
(course_id,lesson_code,slug,title,summary,sequence_no,estimated_minutes,content_markdown,status,version,jurisdiction,regulatory_verified_at,regulatory_review_status,next_review_due)
select c.id,'C3-L05','payment-methodologies','Medicare Payment Calculations and Reimbursement Methodologies',
'Revised Course 3 manuscript; source-checked with final human compliance approval pending.',
5,40,'# C3-L05 — Medicare Payment Calculations and Reimbursement Methodologies
**Version:** 2.0 — regulatory correction  
**Reviewed:** 2026-12-18  
**Jurisdiction:** Original Medicare Part B DMEPOS; payment rules vary by HCPCS and date of service  
**Status:** Revised draft; final human compliance approval required

## Learning objectives
Identify the applicable fee schedule; calculate a simplified allowed amount; distinguish capped rental and oxygen methodologies; and explain the current competitive bidding transition.

## 1. Fee schedule and date of service
CMS DMEPOS fee schedule files identify code-level amounts, payment category, jurisdiction and descriptions. Use the file effective for the date of service and the applicable jurisdiction. CMS has posted the January 2027 DMEPOS fee schedule; do not use a 2026 file to price 2027 services. Check quarterly updates and code changes.

A code''s fee schedule amount does not by itself establish coverage. Confirm the item meets all applicable coverage, documentation, coding and supplier requirements.

## 2. Simplified standard fee-schedule calculation
For many standard fee-schedule items, the allowed charge is generally the lower of the supplier''s actual charge or the applicable fee schedule amount. Medicare''s usual Part B payment share is 80% of the allowed amount after application of any unmet Part B deductible; the beneficiary may be responsible for the deductible and generally 20% coinsurance, subject to assignment, secondary coverage and applicable protections.

**Illustration only:** Supplier charge $600; applicable fee schedule amount $500; deductible already met. Simplified allowed amount = $500; Medicare share = $400; coinsurance = $100. This is not a quote for any HCPCS code.

## 3. Capped rental items
For most capped rental DME items other than power wheelchairs, CMS calculates the monthly fee schedule amount using 10% of the base-year purchase price (updated under applicable rules) for months 1–3 and 7.5% from month 4 onward. Continuous use generally is limited to 13 rental months, after which ownership generally transfers to the beneficiary. Complex rehabilitative power wheelchairs have separate purchase/payment provisions. Power wheelchair capped rental percentages differ from the general capped-rental formula; do not apply the 10%/7.5% example to them.

Use the current HCPCS code''s payment category and CMS/DME MAC instructions to establish whether capped rental applies.

## 4. Oxygen equipment
Oxygen equipment has its own statutory payment rules. Medicare''s monthly rental payment for covered oxygen equipment generally may not continue beyond 36 months of continuous use. The reasonable useful lifetime (RUL) is generally five years. After the 36-month rental cap, monthly payment for oxygen contents may continue when applicable, and in-home maintenance and servicing payments for certain supplier-owned concentrators/transfilling equipment may be available at six-month intervals beginning six months after the cap, for the remainder of the RUL when medical need continues. Portable equipment add-ons and high-flow adjustments have specific rules; in qualifying cases, only the higher applicable adjustment is paid, not both. Never use the capped-rental formula for oxygen.

## 5. Competitive bidding — current status at review date
CMS states a temporary gap period began January 1, 2024, after Round 2021 contracts expired. CMS Round 2028 bidding registration opened December 1, 2026 and closes February 1, 2027; the bid window is January 5–March 10, 2027. Round 2028 contracts and single payment amounts are scheduled to take effect January 1, 2028. Do not describe Round 2028 contract prices as currently effective in 2026. Check the live CMS program page for subsequent changes.

## 6. Calculation control
Before pricing a claim, confirm date of service, HCPCS code, jurisdiction, payment category, fee schedule version, purchase/rental status, modifiers, units, competitive bidding applicability, deductible and assignment status.

## Assessment
1. Which fee schedule should price a 2027 date of service? **The applicable 2027 file/effective update.**
2. Is the supplier''s charge always the allowed amount? **No; generally the lower of actual charge or applicable fee schedule for standard fee-schedule items.**
3. Does the standard 10%/7.5% capped rental formula apply to all DME? **No; power wheelchairs and other categories have distinct rules.**
4. What is the general oxygen equipment rental cap? **36 monthly rental payments.**
5. Are Round 2028 single payment amounts effective during the 2026 gap period? **No.**

**Suggested pass score:** 80%.

## Official sources
- CMS DMEPOS Fee Schedule Files: https://www.cms.gov/medicare/payment/fee-schedules/dmepos/dmepos-fee-schedule
- CMS CY 2027 update (MM14697): https://www.cms.gov/files/document/mm-14697-dmepos-fee-schedule-cy-2027-update.pdf
- CMS DMEPOS Payment Policies: https://www.cms.gov/medicare/payment/fee-schedules/durable-medical-equipment-prosthetic-devices-prosthetics-orthotics-supplies/payment-policies-dmepos-items-services
- CMS DMEPOS Competitive Bidding: https://www.cms.gov/medicare/payment/fee-schedules/dmepos-competitive-bidding
- Round 2028 official dates: https://dmeposcompetitivebid.cms.gov/node/813
','draft',2,'US - Original Medicare Part B DMEPOS',
'2026-12-18','pending_human_review','2027-03-18'
from public.learning_courses c where c.course_code='C3'
on conflict (lesson_code) do update set title=excluded.title,summary=excluded.summary,
estimated_minutes=excluded.estimated_minutes,content_markdown=excluded.content_markdown,
status='draft',version=2,regulatory_verified_at=excluded.regulatory_verified_at,
regulatory_review_status='pending_human_review',next_review_due=excluded.next_review_due,updated_at=now();
insert into public.learning_assessments(lesson_id,title,passing_score,max_attempts,is_required,status)
select id,'Medicare Payment Calculations and Reimbursement Methodologies — Knowledge Check',80,3,true,'draft'
from public.learning_lessons where lesson_code='C3-L05'
on conflict (lesson_id) do update set title=excluded.title,passing_score=80,max_attempts=3,is_required=true,status='draft',updated_at=now();
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C3-L05-Q01',1,'Which fee schedule should be used for a 2027 date of service?','single_choice','[{"key":"A","text":"Any saved 2026 file"},{"key":"B","text":"Applicable 2027 file and effective update"},{"key":"C","text":"Supplier retail price list"},{"key":"D","text":"A competitor''s fee schedule"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id
where l.lesson_code='C3-L05'
on conflict (question_code) do update set question_text=excluded.question_text,options=excluded.options,points=1,status='draft';
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select q.id,jsonb_build_array('B'),'Correct answer: B. Refer to the lesson and official source register.'
from public.learning_questions q where q.question_code='C3-L05-Q01'
on conflict (question_id) do update set correct_option_keys=excluded.correct_option_keys,rationale=excluded.rationale,updated_at=now();
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C3-L05-Q02',2,'For many standard fee-schedule items, how is the allowed charge generally determined?','single_choice','[{"key":"A","text":"Supplier charge alone"},{"key":"B","text":"Higher of charge or fee schedule"},{"key":"C","text":"Lower of actual charge or applicable fee schedule amount"},{"key":"D","text":"Beneficiary''s coinsurance"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id
where l.lesson_code='C3-L05'
on conflict (question_code) do update set question_text=excluded.question_text,options=excluded.options,points=1,status='draft';
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select q.id,jsonb_build_array('C'),'Correct answer: C. Refer to the lesson and official source register.'
from public.learning_questions q where q.question_code='C3-L05-Q02'
on conflict (question_id) do update set correct_option_keys=excluded.correct_option_keys,rationale=excluded.rationale,updated_at=now();
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C3-L05-Q03',3,'Does the standard 10%/7.5% capped rental formula apply to every DME item?','single_choice','[{"key":"A","text":"Yes"},{"key":"B","text":"No; power wheelchairs and other categories have distinct rules"},{"key":"C","text":"Only to oxygen"},{"key":"D","text":"Only to prosthetics"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id
where l.lesson_code='C3-L05'
on conflict (question_code) do update set question_text=excluded.question_text,options=excluded.options,points=1,status='draft';
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select q.id,jsonb_build_array('B'),'Correct answer: B. Refer to the lesson and official source register.'
from public.learning_questions q where q.question_code='C3-L05-Q03'
on conflict (question_id) do update set correct_option_keys=excluded.correct_option_keys,rationale=excluded.rationale,updated_at=now();
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C3-L05-Q04',4,'What is the general oxygen equipment rental payment cap?','single_choice','[{"key":"A","text":"13 months"},{"key":"B","text":"24 months"},{"key":"C","text":"36 monthly rental payments"},{"key":"D","text":"60 monthly rental payments"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id
where l.lesson_code='C3-L05'
on conflict (question_code) do update set question_text=excluded.question_text,options=excluded.options,points=1,status='draft';
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select q.id,jsonb_build_array('C'),'Correct answer: C. Refer to the lesson and official source register.'
from public.learning_questions q where q.question_code='C3-L05-Q04'
on conflict (question_id) do update set correct_option_keys=excluded.correct_option_keys,rationale=excluded.rationale,updated_at=now();
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C3-L05-Q05',5,'Were Round 2028 single payment amounts already effective during the 2026 gap period?','single_choice','[{"key":"A","text":"Yes"},{"key":"B","text":"No"},{"key":"C","text":"Only for rural areas"},{"key":"D","text":"Only for contract suppliers"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id
where l.lesson_code='C3-L05'
on conflict (question_code) do update set question_text=excluded.question_text,options=excluded.options,points=1,status='draft';
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select q.id,jsonb_build_array('B'),'Correct answer: B. Refer to the lesson and official source register.'
from public.learning_questions q where q.question_code='C3-L05-Q05'
on conflict (question_id) do update set correct_option_keys=excluded.correct_option_keys,rationale=excluded.rationale,updated_at=now();
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,last_checked_at,verification_notes,is_current)
select id,'cms.gov — official reference','https://www.cms.gov/medicare/payment/fee-schedules/dmepos/dmepos-fee-schedule','official_guidance',
'US - Original Medicare Part B DMEPOS','2026-12-18',
'Reference carried forward from revised lesson; refresh live source and confirm exact policy/version before publication.',true
from public.learning_lessons l where l.lesson_code='C3-L05'
and not exists(select 1 from public.learning_lesson_sources s where s.lesson_id=l.id and s.source_url='https://www.cms.gov/medicare/payment/fee-schedules/dmepos/dmepos-fee-schedule');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,last_checked_at,verification_notes,is_current)
select id,'cms.gov — official reference','https://www.cms.gov/files/document/mm-14697-dmepos-fee-schedule-cy-2027-update.pdf','official_guidance',
'US - Original Medicare Part B DMEPOS','2026-12-18',
'Reference carried forward from revised lesson; refresh live source and confirm exact policy/version before publication.',true
from public.learning_lessons l where l.lesson_code='C3-L05'
and not exists(select 1 from public.learning_lesson_sources s where s.lesson_id=l.id and s.source_url='https://www.cms.gov/files/document/mm-14697-dmepos-fee-schedule-cy-2027-update.pdf');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,last_checked_at,verification_notes,is_current)
select id,'cms.gov — official reference','https://www.cms.gov/medicare/payment/fee-schedules/durable-medical-equipment-prosthetic-devices-prosthetics-orthotics-supplies/payment-policies-dmepos-items-services','official_guidance',
'US - Original Medicare Part B DMEPOS','2026-12-18',
'Reference carried forward from revised lesson; refresh live source and confirm exact policy/version before publication.',true
from public.learning_lessons l where l.lesson_code='C3-L05'
and not exists(select 1 from public.learning_lesson_sources s where s.lesson_id=l.id and s.source_url='https://www.cms.gov/medicare/payment/fee-schedules/durable-medical-equipment-prosthetic-devices-prosthetics-orthotics-supplies/payment-policies-dmepos-items-services');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,last_checked_at,verification_notes,is_current)
select id,'cms.gov — official reference','https://www.cms.gov/medicare/payment/fee-schedules/dmepos-competitive-bidding','official_guidance',
'US - Original Medicare Part B DMEPOS','2026-12-18',
'Reference carried forward from revised lesson; refresh live source and confirm exact policy/version before publication.',true
from public.learning_lessons l where l.lesson_code='C3-L05'
and not exists(select 1 from public.learning_lesson_sources s where s.lesson_id=l.id and s.source_url='https://www.cms.gov/medicare/payment/fee-schedules/dmepos-competitive-bidding');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,last_checked_at,verification_notes,is_current)
select id,'dmeposcompetitivebid.cms.gov — official reference','https://dmeposcompetitivebid.cms.gov/node/813','official_guidance',
'US - Original Medicare Part B DMEPOS','2026-12-18',
'Reference carried forward from revised lesson; refresh live source and confirm exact policy/version before publication.',true
from public.learning_lessons l where l.lesson_code='C3-L05'
and not exists(select 1 from public.learning_lesson_sources s where s.lesson_id=l.id and s.source_url='https://dmeposcompetitivebid.cms.gov/node/813');
insert into public.learning_lessons
(course_id,lesson_code,slug,title,summary,sequence_no,estimated_minutes,content_markdown,status,version,jurisdiction,regulatory_verified_at,regulatory_review_status,next_review_due)
select c.id,'C3-L06','ar-revenue-cycle','Accounts Receivable and Revenue Cycle Management',
'Revised Course 3 manuscript; source-checked with final human compliance approval pending.',
6,40,'# C3-L06 — Accounts Receivable and Revenue Cycle Management
**Version:** 2.0 — regulatory correction  
**Reviewed:** 2026-12-18  
**Jurisdiction:** Original Medicare Part B DMEPOS; apply payer-specific rules for other payers  
**Status:** Revised draft; final human compliance approval required

## Learning objectives
Explain the DMEPOS revenue cycle; monitor claims and receivables; apply Medicare timely filing rules; reconcile remittances; and respond to identified overpayments.

## 1. Revenue cycle
The revenue cycle includes order intake, eligibility/coverage checks, documentation, delivery, coding, claim submission, claim status follow-up, adjudication, payment posting, denial resolution, and reconciliation. Maintain auditable records at each stage.

## 2. A/R aging
Aging buckets such as 0–30, 31–60, 61–90, 91–120 and over 120 days are internal management conventions, not CMS payment deadlines. Segment receivables by payer, claim status, denial reason, dollar value and date of service. Prioritize timely filing risk, documentation requests, rejected claims and older unresolved balances.

## 3. Timely filing
Medicare generally denies claims received more than 12 months (one calendar year) after the date services were furnished. For professional claims, the line-item From date generally controls. Statutory and regulatory exceptions may apply; staff must consult current CMS instructions before relying on an exception.

A claim denied as untimely filed is not an initial determination and is not subject to the ordinary Medicare claims appeal process. Where the supplier is responsible for late filing, the supplier generally may not shift the amount to the beneficiary except for deductible/coinsurance that would have applied if Medicare had paid. Do not present a redetermination as a remedy for an ordinary untimely filing denial.

## 4. Payment posting and reconciliation
Reconcile the 835/ERA or paper remittance to the practice management ledger. Record payments, Group Codes, CARCs, RARCs, deductible, coinsurance, contractual adjustments, offsets and recoupments. Investigate unmatched deposits, unexplained adjustments and duplicate payments. Beneficiary balances must be assessed under assignment, ABN and Medicare beneficiary-protection rules before collection activity.

## 5. Overpayments
An overpayment is an amount received in excess of what is properly payable. Under the Medicare Parts A/B self-identified overpayment rule, a provider or supplier generally must report and return an identified overpayment by the later of 60 days after identification or the applicable cost-report due date. The general lookback period is six years from receipt. “Identification” includes having, or through reasonable diligence should have, determined that an overpayment was received and quantified. Use the applicable CMS/MAC return process and include the required explanation. Do not delay escalation while a potential overpayment is unresolved.

## 6. KPIs
A/R balance, aging distribution, denial rate, clean claim rate, days in A/R, collection rate and appeal success rate are management metrics, not CMS-defined universal standards. Define whether the denominator is claim count, claim-line count or dollars, and use the same definition consistently across reporting periods.

## 7. Case study
A supplier discovers an old unpaid claim in the 91–120 day bucket and a separate potential duplicate payment. Staff should check claim status and timely filing exposure for the unpaid claim, investigate the duplicate payment, quantify any overpayment, and follow the reporting/return process when required. Do not automatically bill the beneficiary for a late-filed claim or unresolved denial.

## Assessment
1. Are A/R aging buckets CMS filing deadlines? **No.**
2. What is the general Medicare timely filing period? **12 months/one calendar year.**
3. Is an ordinary untimely filing denial appealable through redetermination? **No.**
4. What is the general self-identified overpayment return deadline? **Later of 60 days after identification or applicable cost-report due date.**
5. What is the general overpayment lookback period? **Six years from receipt.**

**Suggested pass score:** 80%.

## Official sources
- CMS Medicare Claims Processing Manual, Chapter 1, timely filing: https://www.cms.gov/regulations-and-guidance/guidance/manuals/downloads/clm104C01.pdf
- CMS Medicare Overpayments Fact Sheet: https://www.cms.gov/files/document/medicare-overpayments.pdf
- CMS Medicare Reporting and Returning Self-Identified Overpayments: https://www.cms.gov/newsroom/fact-sheets/medicare-reporting-and-returning-self-identified-overpayments
- CMS Health Care Payment and Remittance Advice: https://www.cms.gov/medicare/coding-billing/electronic-billing/health-care-payment-remittance-advice
- DME MAC Standard Documentation Requirements: https://www.cms.gov/medicare-coverage-database/view/article.aspx?articleid=55426
','draft',2,'US - Original Medicare Part B DMEPOS',
'2026-12-18','pending_human_review','2027-03-18'
from public.learning_courses c where c.course_code='C3'
on conflict (lesson_code) do update set title=excluded.title,summary=excluded.summary,
estimated_minutes=excluded.estimated_minutes,content_markdown=excluded.content_markdown,
status='draft',version=2,regulatory_verified_at=excluded.regulatory_verified_at,
regulatory_review_status='pending_human_review',next_review_due=excluded.next_review_due,updated_at=now();
insert into public.learning_assessments(lesson_id,title,passing_score,max_attempts,is_required,status)
select id,'Accounts Receivable and Revenue Cycle Management — Knowledge Check',80,3,true,'draft'
from public.learning_lessons where lesson_code='C3-L06'
on conflict (lesson_id) do update set title=excluded.title,passing_score=80,max_attempts=3,is_required=true,status='draft',updated_at=now();
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C3-L06-Q01',1,'Are A/R aging buckets such as 0–30 and 31–60 days Medicare filing deadlines?','single_choice','[{"key":"A","text":"Yes"},{"key":"B","text":"No; they are internal management conventions"},{"key":"C","text":"Only for DME MACs"},{"key":"D","text":"Only for Medicare Advantage"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id
where l.lesson_code='C3-L06'
on conflict (question_code) do update set question_text=excluded.question_text,options=excluded.options,points=1,status='draft';
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select q.id,jsonb_build_array('B'),'Correct answer: B. Refer to the lesson and official source register.'
from public.learning_questions q where q.question_code='C3-L06-Q01'
on conflict (question_id) do update set correct_option_keys=excluded.correct_option_keys,rationale=excluded.rationale,updated_at=now();
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C3-L06-Q02',2,'What is the general Medicare timely filing period?','single_choice','[{"key":"A","text":"30 days"},{"key":"B","text":"90 days"},{"key":"C","text":"12 months/one calendar year"},{"key":"D","text":"Three years"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id
where l.lesson_code='C3-L06'
on conflict (question_code) do update set question_text=excluded.question_text,options=excluded.options,points=1,status='draft';
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select q.id,jsonb_build_array('C'),'Correct answer: C. Refer to the lesson and official source register.'
from public.learning_questions q where q.question_code='C3-L06-Q02'
on conflict (question_id) do update set correct_option_keys=excluded.correct_option_keys,rationale=excluded.rationale,updated_at=now();
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C3-L06-Q03',3,'Is an ordinary untimely filing denial appealable through the standard redetermination process?','single_choice','[{"key":"A","text":"Yes"},{"key":"B","text":"No"},{"key":"C","text":"Only with an ABN"},{"key":"D","text":"Only when the charge exceeds threshold"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id
where l.lesson_code='C3-L06'
on conflict (question_code) do update set question_text=excluded.question_text,options=excluded.options,points=1,status='draft';
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select q.id,jsonb_build_array('B'),'Correct answer: B. Refer to the lesson and official source register.'
from public.learning_questions q where q.question_code='C3-L06-Q03'
on conflict (question_id) do update set correct_option_keys=excluded.correct_option_keys,rationale=excluded.rationale,updated_at=now();
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C3-L06-Q04',4,'What is the general self-identified Medicare Parts A/B overpayment return deadline?','single_choice','[{"key":"A","text":"10 days"},{"key":"B","text":"Later of 60 days after identification or applicable cost-report due date"},{"key":"C","text":"One year after audit"},{"key":"D","text":"At annual enrollment"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id
where l.lesson_code='C3-L06'
on conflict (question_code) do update set question_text=excluded.question_text,options=excluded.options,points=1,status='draft';
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select q.id,jsonb_build_array('B'),'Correct answer: B. Refer to the lesson and official source register.'
from public.learning_questions q where q.question_code='C3-L06-Q04'
on conflict (question_id) do update set correct_option_keys=excluded.correct_option_keys,rationale=excluded.rationale,updated_at=now();
insert into public.learning_questions(assessment_id,question_code,sequence_no,question_text,question_type,options,points,status)
select a.id,'C3-L06-Q05',5,'What is the general overpayment lookback period?','single_choice','[{"key":"A","text":"One year"},{"key":"B","text":"Three years"},{"key":"C","text":"Six years from receipt"},{"key":"D","text":"Ten years"}]'::jsonb,1,'draft'
from public.learning_assessments a join public.learning_lessons l on l.id=a.lesson_id
where l.lesson_code='C3-L06'
on conflict (question_code) do update set question_text=excluded.question_text,options=excluded.options,points=1,status='draft';
insert into private.learning_question_keys(question_id,correct_option_keys,rationale)
select q.id,jsonb_build_array('C'),'Correct answer: C. Refer to the lesson and official source register.'
from public.learning_questions q where q.question_code='C3-L06-Q05'
on conflict (question_id) do update set correct_option_keys=excluded.correct_option_keys,rationale=excluded.rationale,updated_at=now();
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,last_checked_at,verification_notes,is_current)
select id,'cms.gov — official reference','https://www.cms.gov/regulations-and-guidance/guidance/manuals/downloads/clm104C01.pdf','official_guidance',
'US - Original Medicare Part B DMEPOS','2026-12-18',
'Reference carried forward from revised lesson; refresh live source and confirm exact policy/version before publication.',true
from public.learning_lessons l where l.lesson_code='C3-L06'
and not exists(select 1 from public.learning_lesson_sources s where s.lesson_id=l.id and s.source_url='https://www.cms.gov/regulations-and-guidance/guidance/manuals/downloads/clm104C01.pdf');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,last_checked_at,verification_notes,is_current)
select id,'cms.gov — official reference','https://www.cms.gov/files/document/medicare-overpayments.pdf','official_guidance',
'US - Original Medicare Part B DMEPOS','2026-12-18',
'Reference carried forward from revised lesson; refresh live source and confirm exact policy/version before publication.',true
from public.learning_lessons l where l.lesson_code='C3-L06'
and not exists(select 1 from public.learning_lesson_sources s where s.lesson_id=l.id and s.source_url='https://www.cms.gov/files/document/medicare-overpayments.pdf');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,last_checked_at,verification_notes,is_current)
select id,'cms.gov — official reference','https://www.cms.gov/newsroom/fact-sheets/medicare-reporting-and-returning-self-identified-overpayments','official_guidance',
'US - Original Medicare Part B DMEPOS','2026-12-18',
'Reference carried forward from revised lesson; refresh live source and confirm exact policy/version before publication.',true
from public.learning_lessons l where l.lesson_code='C3-L06'
and not exists(select 1 from public.learning_lesson_sources s where s.lesson_id=l.id and s.source_url='https://www.cms.gov/newsroom/fact-sheets/medicare-reporting-and-returning-self-identified-overpayments');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,last_checked_at,verification_notes,is_current)
select id,'cms.gov — official reference','https://www.cms.gov/medicare/coding-billing/electronic-billing/health-care-payment-remittance-advice','official_guidance',
'US - Original Medicare Part B DMEPOS','2026-12-18',
'Reference carried forward from revised lesson; refresh live source and confirm exact policy/version before publication.',true
from public.learning_lessons l where l.lesson_code='C3-L06'
and not exists(select 1 from public.learning_lesson_sources s where s.lesson_id=l.id and s.source_url='https://www.cms.gov/medicare/coding-billing/electronic-billing/health-care-payment-remittance-advice');
insert into public.learning_lesson_sources(lesson_id,source_name,source_url,source_type,jurisdiction,last_checked_at,verification_notes,is_current)
select id,'cms.gov — official reference','https://www.cms.gov/medicare-coverage-database/view/article.aspx?articleid=55426','official_guidance',
'US - Original Medicare Part B DMEPOS','2026-12-18',
'Reference carried forward from revised lesson; refresh live source and confirm exact policy/version before publication.',true
from public.learning_lessons l where l.lesson_code='C3-L06'
and not exists(select 1 from public.learning_lesson_sources s where s.lesson_id=l.id and s.source_url='https://www.cms.gov/medicare-coverage-database/view/article.aspx?articleid=55426');
commit;
-- Expected after test-database seed: 1 course, 6 lessons, 6 assessments, 30 questions, 30 answer keys.
-- All statuses remain draft; regulatory_review_status remains pending_human_review.
