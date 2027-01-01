update public.learning_lessons
set content_markdown = replace(
  content_markdown,
  'HCPCS Level I consists of CPT codes maintained by the American Medical Association. HCPCS Level II codes are maintained by CMS and generally identify products, supplies, equipment and services not represented by CPT. A code''s existence does not establish Medicare coverage, medical necessity, or payment eligibility.',
  'HCPCS has multiple levels. This lesson focuses on HCPCS Level II identifiers used in DMEPOS. HCPCS Level II codes are maintained by CMS and generally identify products, supplies, equipment and services. A code''s existence does not establish Medicare coverage, medical necessity, or payment eligibility.'
),
version = version + 1,
updated_at = now()
where lesson_code = 'C3-L02'
  and status = 'draft'
  and content_markdown like '%HCPCS Level I consists of CPT codes%';