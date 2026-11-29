# Case Study: DO 118-12 Enforcement Gap — Bus Drivers and Conductors

## The problem, in one paragraph

Marvin Yocte, president of the union at Fermina (106 drivers and conductors), testified publicly about conditions in the bus sector: 22-hour shifts, wages as low as ₱149, ₱307, ₱372 (below NCR minimum), no rest areas, no comfort rooms, no clinic access when sick, and SSS/PhilHealth/Pag-IBIG contributions that are "bungay-bungay" (partial, unverified). The legal framework already exists: **DOLE Department Order No. 118-12 (2012)** — the Basic Rights of Workers in the Transport Sector — and **LTFRB Memorandum Circular 2011-2001**. Both are 13 years old. Both are still not enforced in Metro Manila and the provinces. The problem is not a missing law. **The problem is a missing verification mechanism.**

## What DO 118-12 actually requires

| Section | Requirement |
|---|---|
| §4 (Working Hours) | 8 hours regular, max 12 hours with overtime pay |
| §5 (Wages) | Minimum wage compliance; overtime; night differential |
| §6 (Benefits) | SSS, PhilHealth, Pag-IBIG contributions current and correct |
| §7 (OSH) | Rest areas, comfort rooms, safe vehicles, health services |
| §8 (Health) | Clinic access, medical check-ups, first aid |
| §9 (Grievance) | Union voice, complaint mechanism |

**All of these are violated in the Fermina testimony.** The question is: why has DOLE not enforced them for 13 years?

## The enforcement failure, decomposed

| Failure | Why DOLE can't see it | Missing mechanism |
|---|---|---|
| 22-hour shifts | Payroll and dispatch logs are paper | Real-time shift tracking |
| ₱149 wages | Payslips not audited in real time | Verified payslip attestation |
| SSS/PhilHealth/Pag-IBIG gaps | Employer self-reports | Independent remittance audit |
| No CR, no rest area | Facility audits are periodic | Immutable facility checklist |
| DOLE reports "walang paglabag" | Filings are unaudited | Audit trail with hashes |
| Workers can't report | Fear of retaliation | Anonymous, verifiable intake |
| Union voice ignored | No safe voting | Commit-reveal union votes |

## How deployed contracts close the gap

All contracts below are live on Sepolia, verified on Etherscan, and free to use.

### 1. Working hours → `ExecutiveManagementRegistry`
- **Address:** `0xA8c01f7716C21E72a63eaf8ac49966DD36e7C807`
- **Mechanism:** Each shift logged as an on-chain entry. Start time, end time, vehicle, route. Auto-flag if >8h (regular) or >12h (with OT required).
- **On Fermina:** 22-hour shifts would have been flagged **on day one** — not after 13 years of union complaints.

### 2. Wage compliance → `HumanProvenanceRegistry`
- **Address:** `0xF45139F0944Bf994242EE0cFC0e539c3a86094d1`
- **Mechanism:** Each payslip hashes to on-chain record. Auditor compares hash against NCR wage order. Mismatch = flag.
- **On Fermina:** A ₱149 wage in 2025 NCR would be flagged automatically. No more "bungay-bungay" ambiguity.

### 3. SSS / PhilHealth / Pag-IBIG → `HumanProvenanceRegistry`
- **Mechanism:** Monthly remittance attestation from employer, hash of official receipt. Auditor reconciles against employee list.
- **On Fermina:** 106 employees × 3 agencies × 12 months = 3,816 attestations per year. All verifiable.

### 4. OSH facilities → `PublicProjectMilestoneEscrow`
- **Address:** `0x620d31743ca4D209714070Ab3f0036aD987F7189`
- **Mechanism:** Fund rest-area / CR / clinic upgrades. Release only when facility is verified by auditor. No lump sum.
- **On Fermina:** If DOLE mandated rest areas, funds release only on proof of construction. Not "we will build" — "we built."

### 5. Worker complaints → `WhistleblowerProtectionRegistry`
- **Address:** `0xa31D788AD00902Ffb8cA2d4e709B117ECC841e6b`
- **Merkle root:** `0xc559cb3b8754e04ebc7d4386792b41f9e016c75ee1580a14f4a1025a550cf060`
- **Mechanism:** Anonymous, zero-knowledge-proof-protected complaint. Source never exposed. Auditor verifies.
- **On Fermina:** Fear of retaliation eliminated. A driver can report a 22-hour shift without losing their job.

### 6. DOLE audit trail → `AuthenticityOracle`
- **Address:** `0x9b98823C96100d3899F2BFa05311A44E342e4C57`
- **Mechanism:** Each DOLE inspection report hashed. If a report says "no violations" but worker complaints say otherwise, the mismatch is visible.
- **On Fermina:** No more "DOLE says clean" when workers say broken.

### 7. Union votes → `AnonymousBallotShield`
- **Address:** `0xB989B73141cAC1c93589703622567e7FFE7Be251`
- **Mechanism:** Commit-reveal voting on CBA, grievances, collective action. No intimidation. No vote-buying.
- **On Fermina:** 106 workers vote without fear.

### 8. Repeat offenders → `ReputationTimelockGovernor`
- **Address:** `0x4ECe62D25006f6a789067bb5c38c6dd83dD1Ea22`
- **Mechanism:** Each violation has a correction deadline. Missed = auto-flag + public. Second miss = franchise review trigger.
- **On Fermina:** If warnings had been issued and missed in 2015, escalation by 2017. Not 2025.

### 9. LGU monitoring → `CityCellRegistry`
- **Address:** `0xeE763644E341F51C6bab71706a5c11058E0519B3`
- **Mechanism:** Each bus company's home LGU registers as a cell. Named CityLead, 2+ operators, auditor. Each shift logged in LGU's cell.
- **On Fermina:** Quezon City LGU monitors Fermina directly. No waiting for national DOLE.

### 10. Complaint escalation → `TierEscalationRegistry`
- **Address:** `0x33d50C48CF116d99a803FB038802588C75511E45`
- **Mechanism:** Tier 1 (company HR) → Tier 2 (DOLE regional) → Tier 3 (DOLE central / Blue Ribbon). Auto-escalates on unmet deadline.
- **On Fermina:** Worker complaint doesn't die at HR. Escalates automatically.

## The structural insight

**DO 118-12 has existed for 13 years.** Workers have complained for 13 years. DOLE has inspected for 13 years. The violations continue.

**Why?** Because there is no verification mechanism. DOLE reports say "clean" because the filings say "clean." Worker complaints can't be verified because they're anonymous (or fear being named). Payroll data is opaque. Shift data is paper.

**Our stack is not a new law.** It's the **verification layer** that DO 118-12 always needed.

## The free pilot offer

We offer DOLE and LTFRB a **free, 90-day pilot** on one bus company:

- Log every shift on-chain
- Hash every payslip
- Attest every SSS/PhilHealth/Pag-IBIG remittance
- Enable anonymous worker complaints
- Publish facility audit results
- Auto-flag missed corrections

Zero cost. Zero obligation. Public data. If it works, expand. If not, walk away.

## What this changes for Marvin Yocte and Fermina

Today: 13 years of complaints, no enforcement, 22-hour shifts continue.

With this stack: Every shift logged. Every payslip verified. Every complaint preserved. Every deadline enforced. Every union vote protected.

The technology exists. The law exists. **Only the mandate is missing.**

## References

- DOLE Department Order No. 118-12 (2012) — Basic Rights of Workers in the Transport Sector
- LTFRB Memorandum Circular 2011-2001 — Bus franchise and labor standards
- Labor Code of the Philippines, Arts. 83, 87, 243
- RA 11058 — OSH Standards
- Public testimony: Marvin Yocte, President, Fermina Union, 2025
- All contract addresses verified on Sepolia Etherscan

---

*Prepared: 2025-11-29. This document makes no claim of wrongdoing by any specific bus company. It documents the enforcement gap in DO 118-12 and proposes a mechanism to close it. All contract addresses are live and verifiable.*
