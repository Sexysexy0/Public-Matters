# Public-Matters

Open infrastructure for **transparent, verifiable public governance** — on-chain.

**25 deployed and verified smart contracts** on Sepolia. **780 passing tests.** MIT license.

## What this is

A set of open-source smart contracts that makes public accountability **structural** rather than personal:

- **Escrow with milestones** — funds release only when work is verified
- **Immutable decision logs** — every decision, timestamped
- **Anonymous whistleblower intake** — verifiable, source-protected
- **Timelock governance** — missed deadlines auto-flag, publicly
- **Attestation registries** — documents hashed, tamper-evident
- **AI guardrails** — AI actions require named human approval
- **City cell framework** — autonomous local units with named leaders, succession enforced

## Why it exists

Every major public-integrity failure — delayed infrastructure, opaque permits, system loss pass-through, AI-generated slop in government reports — shares a structural cause: **information asymmetry**. The public pays but cannot see. Regulators see but cannot verify. The entities that charge them profit from opacity.

These contracts remove that asymmetry. Not through accusation — through mechanism.

## What's deployed

All contracts verified on Sepolia Etherscan. Full inventory in [docs/deployments.md](docs/deployments.md).

| Layer | Key contracts |
|---|---|
| **Core** | OperatorPrivilegesV2, InfrastructureCircuitBreaker |
| **Governance** | ExecutiveManagementRegistry, TechCouncilGovernance, AnonymousBallotShield, ReputationTimelockGovernor |
| **Escrow** | PublicProjectMilestoneEscrow, ImpactBondEscrowV2, EnvironmentalBondEscrowV2, MilestoneMaintenanceEscrowV2 |
| **AI guardrails** | AIAgentGuardianRegistry, AgentTelemetryRegistry, AIVetoPowerRegistry, TierEscalationRegistry |
| **Provenance** | HumanProvenanceRegistry, DecentralizedSearchIndex, AuthenticityOracle |
| **Finance** | ImpactRevenueSharePool, QuadraticFundingTreasury |
| **Compliance** | WhistleblowerProtectionRegistry, DisasterAidDistributionRegistry, CapacityAllocationRegistry, MeritocraticHiringRegistry |
| **Civic** | CityCellRegistry |

## Case studies

- **[NLEE / Padilla case](docs/case-nlee-padilla.md)** — 18-year concession delay, alleged ₱100M permit ask, mapped to deployed contracts
- **[EPIRA system loss](docs/case-epira-system-loss.md)** — automatic pass-through design flaw and the amendment fix

## Policy frameworks

- **[System Loss Accountability Act](docs/epira-draft-bill-framework.md)** — draft amendment for legislative staff
- **[City Cell Playbook](docs/city-cell-playbook.md)** — how to onboard an LGU

## Outreach

Ready-to-send letters to:
- [ERC](docs/outreach/letter-erc.md) — free transparency pilot for system loss disclosure
- [Senate Committee on Energy](docs/outreach/letter-senate-energy.md) — technical input for EPIRA amendment
- [Blue Ribbon Committee](docs/outreach/letter-blue-ribbon.md) — transparency tool for NLEE investigation
- [DPWH](docs/outreach/letter-dpwh-nlee.md) — milestone registry for NLEE project
- [Distribution utilities](docs/outreach/email-utilities.md) — voluntary transparency pilot

## How to use this

**If you're a regulator:** pick one contract, request a free pilot, we deploy. No cost, no obligation.

**If you're a legislator:** reference the draft frameworks. They're public domain. Adapt and file.

**If you're a citizen:** read [docs/](docs/). All addresses verifiable on Etherscan. All contracts open source.

**If you're a developer:** fork the repo, deploy your own instance, add contracts. MIT license.

## How to verify

Every deployed contract address is on Sepolia Etherscan. Example:

```
https://sepolia.etherscan.io/address/0xeE763644E341F51C6bab71706a5c11058E0519B3
```

Every test run is reproducible:

```bash
forge test
```

## Status

- **Network:** Sepolia testnet (mainnet deploy pending)
- **Test coverage:** 780 passing, 0 failures
- **License:** MIT (public domain equivalent)
- **Maintainer:** [Your entity name]
- **Contact:** github.com/Sexysexy0/Public-Matters/issues

## The offer

Any honest official, utility, or agency that welcomes transparency is welcome to use these contracts. Any that doesn't should explain why.

The technology exists. The mechanism is ready. The only thing missing is the mandate.

---

*This repository makes no claim of wrongdoing by any individual or entity. It documents structural failure modes and provides mechanisms to fix them.*
