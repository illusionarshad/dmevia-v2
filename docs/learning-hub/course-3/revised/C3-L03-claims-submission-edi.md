# C3-L03 — Medicare Claims Submission and Electronic Billing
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
Suppliers must complete applicable Medicare EDI enrollment and use compliant systems and approved connectivity. Claims may be transmitted directly or through a billing service/clearinghouse or the DME MAC's designated electronic pathway. Outsourcing transmission does not transfer the supplier's responsibility for accurate, complete and compliant claims.

For DME MAC claims, consult the Common Electronic Data Interchange (CEDI) resources and the assigned DME MAC's current instructions. Do not describe CEDI as a generic clearinghouse.

## 3. DME MAC jurisdiction
Most DMEPOS claims are submitted to the DME MAC serving the geographic area where the beneficiary permanently resides. The beneficiary's permanent address is the jurisdiction rule; ZIP code tools may help identify the applicable contractor but are not the legal definition. Certain special categories of items may have different billing instructions, so verify the CMS jurisdiction guidance.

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
4. What determines most DMEPOS claim jurisdiction? **Beneficiary's permanent residence.**
5. Does a clearinghouse remove supplier responsibility? **No.**

**Suggested pass score:** 80%.

## Official sources
- CMS Medicare Billing: CMS-1500 and 837P: https://www.cms.gov/files/document/mln006976-medicare-billing-cms-1500-837p.pdf
- CMS ASCA / Electronic Billing: https://www.cms.gov/medicare/coding-billing/electronic-billing
- CMS Medicare Claims Processing Manual, Chapter 24: https://www.cms.gov/regulations-and-guidance/guidance/manuals/downloads/clm104c24.pdf
- CMS Medicare Claims Processing Manual, Chapter 1, DMEPOS jurisdiction: https://www.cms.gov/regulations-and-guidance/guidance/manuals/downloads/clm104C01.pdf
- CEDI: https://www.dmeposcedi.com/
