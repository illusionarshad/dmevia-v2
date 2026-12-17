# Course 3 Regulatory Correction Log — 2026-12-18
**Applies to:** C3-L01 through C3-L06  
**Source of truth:** CMS and the applicable DME MAC policy/article for the beneficiary, item, jurisdiction and date of service.  
**Disposition:** Six revised lesson drafts committed. Not yet production-approved.

## Revised files
- `C3-L01-billing-fundamentals.md`
- `C3-L02-hcpcs-modifiers-units.md`
- `C3-L03-claims-submission-edi.md`
- `C3-L04-denials-appeals.md`
- `C3-L05-payment-methodologies.md`
- `C3-L06-ar-revenue-cycle.md`

## High-impact corrections incorporated
1. SWO elements and timing; WOPD applies only to items on the current Required List; current list must be checked live.
2. Seven-year POD retention from date of service.
3. CMN/DIF no longer required for dates of service on/after 2023-01-01.
4. Refill confirmation within 30 calendar days of expected end and delivery no sooner than 10 calendar days before end; no automatic shipment.
5. Modifiers treated as code-/policy-specific. KX is not universal; GA/GZ are tied to ABN status in applicable medical-necessity denial circumstances.
6. 837P distinguished from paper CMS-1500; ASCA electronic filing requirement and exceptions noted.
7. DME MAC jurisdiction stated as beneficiary permanent residence, with exceptions to verify.
8. TA1, 999, 277CA, 276/277 and 835 differentiated; acknowledgements do not equal payment.
9. Original Medicare FFS appeal periods and 2027 AIC thresholds corrected; ordinary untimely filing denials are not appealable as initial determinations.
10. Standard capped-rental percentages distinguished from power wheelchair rules; oxygen 36-month rental cap and post-cap payments explained separately.
11. 2027 fee schedule used for 2027 dates of service; Round 2028 dates accurately identified; no premature assertion that 2028 SPAs are in effect.
12. Timely filing and overpayment rules stated with appropriate limitations.

## Current official sources verified
- CMS DMEPOS General Documentation Requirements: https://www.cms.gov/training-education/medicare-learning-networkr-mln/compliance/medicare-provider-compliance-tips/dmepos-general-documentation-requirements
- CMS DMEPOS Order and Face-to-Face Requirements: https://www.cms.gov/data-research/monitoring-programs/medicare-fee-service-compliance-programs/medical-review-and-education/dmepos-order-requirements
- CMS DMEPOS Refill Requirements: https://www.cms.gov/dmepos-refill-requirements
- DME MAC Standard Documentation Requirements A55426: https://www.cms.gov/medicare-coverage-database/view/article.aspx?articleid=55426
- CMS HCPCS: https://www.cms.gov/medicare/coding-billing/healthcare-common-procedure-system
- CMS Claims Processing Manual Chapter 20: https://www.cms.gov/regulations-and-guidance/guidance/manuals/downloads/clm104c20.pdf
- CMS Claims Processing Manual Chapter 24: https://www.cms.gov/regulations-and-guidance/guidance/manuals/downloads/clm104c24.pdf
- CMS Claims Processing Manual Chapter 29: https://www.cms.gov/Regulations-and-Guidance/Guidance/Manuals/downloads/clm104c29.pdf
- CMS timely filing, Chapter 1: https://www.cms.gov/regulations-and-guidance/guidance/manuals/downloads/clm104C01.pdf
- CMS DMEPOS fee schedule files: https://www.cms.gov/medicare/payment/fee-schedules/dmepos/dmepos-fee-schedule
- CMS CY 2027 DMEPOS fee schedule update MM14697: https://www.cms.gov/files/document/mm-14697-dmepos-fee-schedule-cy-2027-update.pdf
- CMS DMEPOS payment policies: https://www.cms.gov/medicare/payment/fee-schedules/durable-medical-equipment-prosthetic-devices-prosthetics-orthotics-supplies/payment-policies-dmepos-items-services
- CMS Competitive Bidding: https://www.cms.gov/medicare/payment/fee-schedules/dmepos-competitive-bidding
- CMS Round 2028 registration and bid dates: https://dmeposcompetitivebid.cms.gov/node/813
- CMS Original Medicare appeal pages: https://www.cms.gov/medicare/appeals-grievances/fee-for-service
- CMS CY 2027 ALJ threshold: https://www.cms.gov/medicare/appeals-grievances/fee-for-service/third-level-appeal
- CMS CY 2027 Federal District Court threshold: https://www.cms.gov/medicare/appeals-grievances/fee-for-service/fifth-level-appeal
- CMS Medicare Overpayments fact sheet: https://www.cms.gov/files/document/medicare-overpayments.pdf

## Residual review gates
- **Code-level validation:** Each specific HCPCS/modifier/units example must be checked against the live HCPCS file and the applicable current DME MAC LCD/policy article before it is added to a published course. The revised lessons deliberately avoid presenting universal modifier rules or fabricated current fee amounts.
- **Annual/dynamic content:** Fee schedule, WOPD/face-to-face list, prior authorization list, appeal thresholds, and competitive bidding dates must be refreshed when CMS updates them.
- **Final human review:** A qualified Medicare DMEPOS compliance reviewer must approve the manuscripts before public release.
- **Production:** No Learning Hub SQL seed data or production content has been inserted.
