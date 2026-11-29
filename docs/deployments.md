# Canonical Deployments — Sepolia

All contracts verified on Sepolia Etherscan. Sourcify queue lag expected; Etherscan is authoritative.

## Core
| Contract | Address | Size |
|---|---|---|
| OperatorPrivilegesV2 | `0x1ec4a1fB4e8D297DE39b3995Bcbbd8c5e7fcEF98` | 7070 |
| InfrastructureCircuitBreaker | `0xFd980DF1CB47c6fCCbBD500E677FF6EBeB8FE759` | 1183 |

## Governance
| Contract | Address | Size |
|---|---|---|
| ExecutiveManagementRegistry | `0xA8c01f7716C21E72a63eaf8ac49966DD36e7C807` | 4911 |
| TechCouncilGovernance | `0x3bAf81214A8318085Ee58df68691b70ad38f8dF9` | 2520 |
| AnonymousBallotShield | `0xB989B73141cAC1c93589703622567e7FFE7Be251` | 2682 |
| ReputationTimelockGovernor | `0x4ECe62D25006f6a789067bb5c38c6dd83dD1Ea22` | 4201 |

## Escrow
| Contract | Address | Size |
|---|---|---|
| PublicProjectMilestoneEscrow | `0x620d31743ca4D209714070Ab3f0036aD987F7189` | 3451 |
| ImpactBondEscrowV2 | `0xB9fc53262cf4AaE1E345a745d09f5D4F90c5573e` | 2238 |
| EnvironmentalBondEscrowV2 | `0xDB3E6b6BbF011fd04Aaa24bcCDC41Af3004a0d6a` | 2038 |
| MilestoneMaintenanceEscrowV2 | `0x857723B9E415a2ca575d47De37815E3a8e0468C6` | 2471 |

## AI Guardrails
| Contract | Address | Size |
|---|---|---|
| AIAgentGuardianRegistry | `0xEE3fD13ab83e2bB8Acd35ec418652f966593df31` | 2145 |
| AgentTelemetryRegistry | `0x361F1C7415c9c7d4c7Ace1403EA5833F78F118a1` | 1966 |
| AIVetoPowerRegistry | `0xa8E6323194c73672E977Dfca7c3741d4FE81072B` | (verify) |
| TierEscalationRegistry | `0x33d50C48CF116d99a803FB038802588C75511E45` | 3663 |

## Provenance
| Contract | Address | Size |
|---|---|---|
| HumanProvenanceRegistry | `0xF45139F0944Bf994242EE0cFC0e539c3a86094d1` | 1061 |
| DecentralizedSearchIndex | `0x93806144477F9f13C37a3452867C0c44C5ca29f2` | 2731 |
| AuthenticityOracle | `0x9b98823C96100d3899F2BFa05311A44E342e4C57` | (verify) |

## Finance
| Contract | Address | Size |
|---|---|---|
| ImpactRevenueSharePool | `0x9135023cEcF5b59C816631Bc17036E172091EeC6` | 1787 |
| QuadraticFundingTreasury | `0xA48B9f782D905e83A9eD1995A25463FcB9b7F5f5` | 3107 |

## Compliance
| Contract | Address | Size |
|---|---|---|
| WhistleblowerProtectionRegistry | `0xa31D788AD00902Ffb8cA2d4e709B117ECC841e6b` | 860 |
| DisasterAidDistributionRegistry | `0xf3e870fceCe07A9010800D125856e065D062b08e` | 2770 |
| CapacityAllocationRegistry | `0xc5F019bDfd3249Ee9536dF221e9176450c04570A` | 2429 |
| MeritocraticHiringRegistry | `0x8109684a05d917dd560B58F4EBCBc2c5092124C8` | 2433 |

## Civic
| Contract | Address | Size |
|---|---|---|
| CityCellRegistry | `0xeE763644E341F51C6bab71706a5c11058E0519B3` | 5611 |
| GTACharacterRegistry | `0x4e0d9AC530043B86cB3e87D93da827aC62CDB184` | 3334 |

## Deprecated
| Contract | Old Address | Superseded by |
|---|---|---|
| PublicProjectMilestoneEscrow (v1) | `0x9d306f003F61e178CeFB5eC0d8eFF6331c6CfA23` | `0x620d31...` |
| AIAgentGuardianRegistry (v1) | `0xca46C86F4127315573D108b0Dc08a2b1aA9a4ADE` | `0xEE3fD1...` |
| AuthenticityOracle (v1) | `0x6A03a9280ba799aB79432d12C36F49f5f59Dc39e` | `0x9b9882...` |
| AIVetoPowerRegistry (v1) | `0x79F2e8b23B9Ca092b0Bb535de649470De9a930dF` | `0xa8E632...` |

---
*Source verification ≠ security audit. All writes gated by OperatorPrivilegesV2 at `0x1ec4a1fB4e8D297DE39b3995Bcbbd8c5e7fcEF98`.*
