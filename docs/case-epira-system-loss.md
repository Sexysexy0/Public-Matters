# Case Study: System Loss Pass-Through and the EPIRA Amendment

## Executive Summary

The Electric Power Industry Reform Act (EPIRA, RA 9136, 2001) allows distribution utilities to pass system loss to consumers, up to a cap set by the Energy Regulatory Commission (ERC). This design creates a perverse incentive: utilities recover the cost of energy lost in their own operations from consumers, rather than from their own margins. Consumers end up subsidizing utility inefficiency — both technical (physical losses in lines, transformers) and non-technical (pilferage, metering errors, unbilled consumption).

This brief proposes an EPIRA amendment that removes automatic pass-through, mandates real-time disclosure, penalizes repeated non-technical loss, and adopts on-chain transparency infrastructure to make compliance verifiable by anyone.

## The Structural Problem

### Three reasons automatic pass-through is wrong

1. **Moral hazard.** If you can pass the cost, you have no incentive to reduce it. Utilities profit from *not* investing in loss reduction.

2. **Asymmetric information.** Utilities know their loss data; consumers don't. The ERC cannot verify what it cannot see. Monthly filings are paper-based, delayed, and not independently audited in real time.

3. **Regulatory capture risk.** The cap is set through a process utilities can influence. Even a "fair" cap is a negotiated number, not a market outcome.

### The result

Every Filipino household and business pays for energy they never received. The cost is invisible on the bill — buried in "system loss charge" or "systems loss adjustment." Most consumers cannot distinguish technical from non-technical loss, cannot verify the numbers, and cannot challenge them.

## The Numbers (as reported)

*All figures below are per public statements and should be verified against SEC filings and ERC decisions before final publication.*

| Item | Reported figure |
|---|---|
| System loss recovery (Meralco, 2024) | ~₱40 billion |
| Net income (Meralco, 2024) | ~₱50 billion |
| ERC system loss cap (Meralco) | 7.5% (subject to review) |
| Consumer pass-through | ~₱0.40–0.60 per kWh |
| System loss types | Technical (physical) + Non-technical (pilferage) |

The structural issue does not depend on these exact numbers. Even if the figures shift, the mechanism — consumers paying for utility inefficiency — remains the same.

## What the EPIRA Amendment Should Do

### 1. Eliminate automatic pass-through
System loss becomes a cost of doing business, not a recoverable expense. Utilities absorb it above a technical minimum (e.g., 2–3% for technical loss only). Non-technical loss is never recoverable from consumers.

### 2. Mandatory real-time disclosure
Monthly publication, by feeder, of:
- Technical loss (%)
- Non-technical loss (%)
- Total system loss
- Remediation actions taken

Published on-chain or equivalent immutable medium. Verifiable by consumers, cooperatives, LGUs, ERC, and the Senate.

### 3. Independent audit
Quarterly third-party audit of system loss claims. Auditors certified by ERC. Audit hashes published. Auditor findings reconciled with utility filings.

### 4. Penalty structure
- Non-technical loss above threshold: penalty = 3× the cost to consumers
- Repeat offenses: franchise review
- Over-recovery: mandatory refund with interest, automatic (no consumer filing required)

### 5. Technology mandate
Smart meters, AMI (Advanced Metering Infrastructure), anti-pilferage tech. Rollout within 5 years. Funded through rate base but milestone-gated — no disbursement without proof of deployment.

### 6. Consumer compensation
Any over-recovery refunded to affected consumers. Impact-weighted distribution. Publicly tracked.

## How On-Chain Transparency Fits

Traditional regulatory filings are paper-based, slow, and opaque. On-chain records are:

- **Immutable:** No backdating, no alteration
- **Verifiable:** Any consumer can check
- **Real-time:** Not months-delayed
- **Composable:** Data can be analyzed by anyone

The infrastructure is not a replacement for regulation — it is a transparency layer that makes regulation enforceable.

## Contract Mapping (All Deployed, Verified on Sepolia)

| EPIRA provision | Contract | Address | Function |
|---|---|---|---|
| Monthly disclosure | `ExecutiveManagementRegistry` | `0xA8c01f77...` | Log each filing, KPI, deadline |
| Technical vs non-technical attestation | `HumanProvenanceRegistry` | `0xF45139F0...` | Hash each category per feeder |
| Independent audit | `AuthenticityOracle` | `0x6A03a928...` | Verify audit report hashes |
| Penalty deadlines | `ReputationTimelockGovernor` | `0x4ECe62D2...` | Auto-flag missed remediation |
| Consumer refunds | `ImpactRevenueSharePool` | `0x9135023c...` | Impact-weighted distribution |
| Pilferage reporting | `WhistleblowerProtectionRegistry` | `0xa31D788A...` | Anonymous, verifiable reports |
| Smart meter rollout | `PublicProjectMilestoneEscrow` | `0x620d3174...` | Milestone-gated funding |
| LGU monitoring | `CityCellRegistry` | `0xeE763644...` | Each LGU registers, monitors |
| Consumer vote on rate cases | `AnonymousBallotShield` | `0xB989B731...` | Cooperative / consumer voting |

## Call to Action

**To the President:** certify EPIRA amendment as urgent. Direct the ERC to adopt on-chain transparency standards.

**To Congress:** file the System Loss Accountability Act. Hold hearings with consumer groups, electric cooperatives, and LGUs. Pass before the 2026 election cycle.

**To consumers:** demand transparency. Use the reporting channels. Hold officials accountable.

**To the energy sector:** open the data. The technology exists. The only thing missing is the mandate.

---
*Prepared: 2025-11-28. This document makes no claim of wrongdoing by any individual or company. It documents a structural failure in EPIRA and proposes a mechanism to fix it. All contract addresses are live on Sepolia and verifiable on Etherscan.*
