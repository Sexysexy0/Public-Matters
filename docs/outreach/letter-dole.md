# Letter to the Department of Labor and Employment

**To:** Secretary, Department of Labor and Employment
**CC:** Bureau of Working Conditions, Occupational Safety and Health Center
**From:** Emervin V. Gueco
**Subject:** Free Pilot — On-Chain Verification for DO 118-12 Enforcement
**Date:** [YYYY-MM-DD]

---

Dear Secretary,

We write to offer a free, 90-day pilot that would make Department Order No. 118-12 (2012) **verifiable in real time**. No new law is needed. No new budget. The enforcement mechanism already exists — it just needs to be deployed.

## The Gap

DO 118-12 establishes basic rights for workers in the transport sector: 8-hour shifts (12 with overtime), minimum wage, SSS/PhilHealth/Pag-IBIG compliance, rest areas, comfort rooms, clinic access, grievance mechanism.

Thirteen years after issuance, these rights are still violated in Metro Manila and the provinces. Marvin Yocte (President, Fermina union, 106 workers) recently testified: 22-hour shifts, wages of ₱149/₱307/₱372, no CR, no clinic, no verified benefits. DOLE's inspection reports continue to say "no violations."

The problem is not the law. The problem is that DOLE's only enforcement tool is paper filings, and paper filings can say anything.

## What We Offer

An on-chain verification layer where:
- **Shift hours** are logged per driver, per day, and auto-flagged if >8h or >12h
- **Payslips** are hashed and verified against the current NCR wage order
- **SSS / PhilHealth / Pag-IBIG** remittance is attested monthly, with official receipt hashes
- **OSH facilities** (rest areas, CR, clinic) are logged with audit attestations
- **Worker complaints** are anonymous, zero-knowledge protected, and verifiable
- **Inspection reports** are hashed — no more discrepancy between "clean" reports and worker testimony
- **Correction deadlines** are enforced via timelock; missed deadlines auto-flag publicly

All data is public and verifiable. Workers can check their own hours, payslips, and benefits without going through management.

## Pilot Scope

- **Duration:** 90 days
- **Participants:** 1 bus company (voluntary)
- **Cost to DOLE:** Zero
- **Cost to company:** Zero (we deploy and operate)
- **Data ownership:** Public, permanently
- **Audit:** Independent, DOLE-accredited

If the pilot demonstrates that violations become visible, expand to the sector. If not, we walk away.

## Technical Foundation

- 25+ deployed smart contracts, verified on Sepolia Etherscan
- 780 automated tests, 0 failures
- Open-source repository: github.com/Sexysexy0/Public-Matters
- Case study attached: docs/case-dole-118-12.md
- Fully auditable by DOLE's technical staff before pilot begins

## Request

We request a 30-minute meeting with the Bureau of Working Conditions to present the pilot design. We are available at DOLE's convenience.

Respectfully,

Emervin V. Gueco
Founder, Public-Matters
github.com/Sexysexy0/Public-Matters/issues

*Attachment: docs/case-dole-118-12.md*
