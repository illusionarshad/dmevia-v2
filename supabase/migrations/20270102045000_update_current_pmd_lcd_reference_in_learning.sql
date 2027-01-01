update public.learning_lessons
set content_markdown = replace(
  replace(
    replace(content_markdown,
      '**Version:** 2.0 — regulatory correction',
      '**Version:** 2.1 — current-source update'),
    '**Reviewed:** 2026-12-18',
    '**Reviewed:** 2027-01-02'),
  'CMS LCD L33789, Power Mobility Devices — v38 effective through 2026-12-19; v49 future effective 2026-12-20:',
  'CMS LCD L33789, Power Mobility Devices — v49 effective 2026-12-20 and currently in effect; v38 was effective through 2026-12-19:'
),
version=version+1,updated_at=now()
where lesson_code='C3-L01' and status='draft'
  and content_markdown like '%v49 future effective 2026-12-20%';

update public.learning_lesson_sources
set source_name='CMS LCD L33789 — Power Mobility Devices (version 49; effective 2026-12-20; currently in effect)',
    source_version='CMS MCD LCD L33789 v49; Revision R10 effective 2026-12-20; verified 2027-01-02',
    last_checked_at=now(),is_current=true
where source_url='https://www.cms.gov/medicare-coverage-database/view/lcd.aspx?lcdid=33789&ver=49'
  and source_version like '%future effective%';