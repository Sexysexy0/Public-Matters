# Deployment notes

## forge 1.8.3 constructor-arg bug

`forge create` and `forge script` in forge 1.8.3 miscount constructor
arguments when passed via `--constructor-args`. The reported count is
wrong (reports N+2 for any N-arg constructor). Broadcast then reverts
after consuming the full gas limit, which looks like OOG but is
actually argument decoding.

Workaround: use `--constructor-args-path` with a JSON array.

    echo '["0xabc...", "0xdef..."]' > /tmp/args.json
    forge create src/My.sol:My \
      --rpc-url $RPC_URL \
      --private-key $PRIVATE_KEY \
      --constructor-args-path /tmp/args.json \
      --broadcast

Do not use `--constructor-args` on this forge version.

## Sepolia deployment (2026-10-11)

Registry:   0x948e9059c465980b5bE186212d09720F5D1D03f4
Integrator: 0x7C332bbEfe2F96eFf7850482A8D25EFd2f0f7B11

Constructor args:
- Registry:   OperatorPrivilegesV2 = 0x1ec4a1fB4e8D297DE39b3995Bcbbd8c5e7fcEF98
- Integrator: OperatorPrivilegesV2,
              AIDecisionAudit    = 0x9E93a6A3421AD0F8F029406aC3Ce3E21e8544074,
              Registry           = 0x948e9059c465980b5bE186212d09720F5D1D03f4

Deployer: 0x6bDf6D887038AB97957c2f57d05eDd0eb338589A
Owner of OperatorPrivilegesV2: 0xE696BaD9ee41affE5865344B1197C5A18dd7c7F6

## Post-deploy step (pending)

The integrator must be registered as an operator before it can write
audit records. The call is:

    addOperator(0x7C332bbEfe2F96eFf7850482A8D25EFd2f0f7B11)

on OperatorPrivilegesV2 (0x1ec4a1fB4e8D297DE39b3995Bcbbd8c5e7fcEF98).

Requires the owner (0xE696...c7F6). Interface unknown as of this
writing; registration not performed.

Until executed, the registry functions standalone. Audit records do
not populate. This is a post-deploy step, not a blocker.

Verify registration after executing:

    cast call 0x1ec4a1fB4e8D297DE39b3995Bcbbd8c5e7fcEF98 \
      "isOperator(address)(bool)" \
      0x7C332bbEfe2F96eFf7850482A8D25EFd2f0f7B11 \
      --rpc-url $RPC_URL

## Multisig registration status

AIGovernanceMultisig (0xE696BaD9ee41affE5865344B1197C5A18dd7c7F6)
owns OperatorPrivilegesV2 (0x1ec4a1fB4e8D297DE39b3995Bcbbd8c5e7fcEF98).
Threshold: 2-of-3.

Signers:
  0xF66b23603160dd880Ad1f77E459E014aFfcc6511
  0xF580403f2Fb2075984a36FF41504b6ADD151C721
  0x4b902973767F2315758CC051A78089f90981a820

Deployer (0x6bDf6D887038AB97957c2f57d05eDd0eb338589A) is NOT a signer.

## Register BudgetAuditIntegrator as operator (pending)

Through the multisig:

    MSIG=0xE696BaD9ee41affE5865344B1197C5A18dd7c7F6
    OPV2=0x1ec4a1fB4e8D297DE39b3995Bcbbd8c5e7fcEF98
    INTEGRATOR=0x7C332bbEfe2F96eFf7850482A8D25EFd2f0f7B11

    DATA=$(cast calldata "addOperator(address)" $INTEGRATOR)

    # From signer 1 wallet:
    cast send $MSIG "createProposal(address,uint256,bytes,string)" \
      $OPV2 0 $DATA "Register BudgetAuditIntegrator as operator"

    # From signer 1 and signer 2 wallets (each approves; auto-executes at 2/3):
    cast send $MSIG "approve(uint256)" <PROP_ID>

Verify:
    cast call $OPV2 "isOperator(address)(bool)" $INTEGRATOR

## First live proposal (Sepolia)

Proposal ID: 0xb0d8e5ac9542abc54f977947a0848ec1aae5926faf6b75cccdfd0c95cb56e27f
Registry:    0x948e9059c465980b5bE186212d09720F5D1D03f4
Title:       Universal Healthcare 2027
Category:    health
Amount:      1 ETH (test)
Tier:        OPERATOR
Tx:          0xf2f0264cad9eab5f5cb9c84ff51469b08536d34ea9b17299bfd4ce01763e22df

Query at:
  https://sepolia.etherscan.io/address/0x948e9059c465980b5bE186212d09720F5D1D03f4

## Superseded deployment 1

0x948e9059c465980b5bE186212d09720F5D1D03f4 deployed before the
recordAudit stage guard was added. Contains one proposal
(0xb0d8e5ac...) that was marked AUDITED from DELIBERATING stage,
demonstrating the bug in a live record. Left on-chain as a
historical artifact.

## Superseded deployment 2

0xB41D91751D209859037FE850A86b886AB9796e70 deployed during a
patch attempt where the source edit failed before broadcast.
Bytecode is identical to deployment 1. No proposals.

## Full lifecycle demo — fixed registry (2026-10-11)

Registry: 0x8E4f12c712E9d995a6C226a2d7a79c8403E5De53 (with recordAudit guard)

Proposal 0x369e92b34fa6a1fce76708ad18df4597b64ec7fd72a12ea6b592af809c5ad935:

  stage:            AUDITED
  requiredTier:     OPERATOR
  votesFor:         2
  boardVotesFor:    1
  disbursedAmount:  1 ETH
  disbursements:    Q1 Hospitals 0.6 ETH (evidence 0x9f9f74f1...)
                    Q2 Clinics   0.4 ETH (evidence 0x5423975c...)
  auditVerdict:     "PASSED - funds used as intended"

Verification of the fix — an attempt to audit the proposal from
APPROVED stage (before disbursement) was made at block 11889696.
Result: status 0, revertReason "Not completed". The guard fires.

Category summary for "health":
  proposed:  1e18
  approved:  1e18
  disbursed: 1e18

Full lifecycle query from any block explorer:
  https://sepolia.etherscan.io/address/0x8E4f12c712E9d995a6C226a2d7a79c8403E5De53

This is the worked example from BUDGET-TRANSPARENCY-001, running.

## Supermajority demo — sole-actor flag (2026-10-11)

Registry: 0x8E4f12c712E9d995a6C226a2d7a79c8403E5De53

Configured composition: 3 board seats, 10000 bps stockholders.
Created proposal at Tier.SUPERMAJORITY (enum 3).
Deployer cast 2/3 board votes AND 7000 bps stockholder vote.
Approval required: board >= 2 AND stockholders >= 6667 bps.

Result: proposal APPROVED. getAction() shows soleActor = deployer.

This is Option C in practice: the contract does not block a single
actor from carrying a supermajority tier. It records it, permanently,
in the audit trail. A citizen querying the action sees both the tier
required and the fact that one address alone satisfied it.

When additional operators and stockholders are registered, the flag
stops firing on its own — no contract change required.

## Canonical deployment v4 (2026-10-11)

Registry:   0xcC0Bc1a6CF61De621952b5d74983577b306c2930
Integrator: 0x6075F5E8cA4975094347f7D5F9F843324Bb58367

Both source-verified on Etherscan.

Includes two fixes discovered during live testing:

1. recordAudit stage guard (from v3)
   - reverts with "Not completed" unless the proposal reached COMPLETED
   - verified live on v3 at block 11889696

2. meetsThreshold fail-closed (new in v4)
   - non-OPERATOR tiers cannot be satisfied when boardTotal or
     stockholderTotal is 0
   - verified live on v4 at block 11889848: proposal 0x01686651...
     reverted with "Tier not achieved" before composition was set;
     same proposal approved after setComposition(3, 10000)

Superseded deployments (all left on-chain as historical records):
  0x948e9059c4...  v1, first deploy, recordAudit unguarded
  0xB41D9175...    v2, bytecode identical to v1 (patch failed to apply)
  0x8E4f12c7...    v3, recordAudit guarded, meetsThreshold fail-open
  0x7C332bbEfe...  integrator v1, points at v1 registry

## TaxTransparencyRegistry (2026-10-11)

Registry: 0xdc1ec6d8C78DF97fA09AAE37Dcb07C1F76639D5C
Constructor: OperatorPrivilegesV2 = 0x1ec4a1fB4e8D297DE39b3995Bcbbd8c5e7fcEF98
Deployer: 0x6bDf6D887038AB97957c2f57d05eDd0eb338589A
Tx: 0xd491a7f66d12f146b2306e81a548c83d4c375e785221093e1777a0c9436d52b8

Source-verified on Etherscan.

Two submission channels:
  - BIR_OPERATOR: onlyOperator (gated by OperatorPrivilegesV2)
  - TAXPAYER: permissionless, permanently attributed on-chain

Salted taxpayer hash, shared reduction base for two-sided rate
comparison. Reduction rates readable via getRDOReductionRate,
getExaminerReductionRate, getCategoryReductionRate.

Mission doc: docs/missions/TAX-TRANSPARENCY-001.md

## TaxTransparencyRegistry demo (2026-10-11)

Registry: 0xdc1ec6d8C78DF97fA09AAE37Dcb07C1F76639D5C

Data filed:
  Assessment 0x9f3df4d8... — RDO-039, examiner-042, MSME, PHP 5,000
    recordedBy: 0x6bDf...589A (BIR operator)
  Reduction (BIR):     500 (10%)  — recordedBy: 0x6bDf...589A
  Reduction (taxpayer): 4000 (80%) — recordedBy: 0xD489...2A01
  Payment:             1000       — recordedBy: 0xD489...2A01

Read back:
  getRDOReductionRate(RDO-039, BIR_OPERATOR)  -> 1000 bps (10%)
  getRDOReductionRate(RDO-039, TAXPAYER)      -> 8000 bps (80%)
  getCategoryReductionRate(MSME, BIR_OPERATOR) -> 1000 bps
  getCategoryReductionRate(MSME, TAXPAYER)     -> 8000 bps
  getTotals()                                  -> (5000, 4500, 1000)
  Counts                                       -> (1, 2, 1)

Two-sided reduction rates against a shared base assessment. The gap
between the two submitters is the signal. This is the mission of
TAX-TRANSPARENCY-001, demonstrated end-to-end on Sepolia.

Gas observations (for future demos):
  recordAssessment:  estimate 1.92M, actual ~1.9M  (use 2.5M limit)
  recordReduction:   estimate 2.04M, actual 2.02M  (use 3.0M limit)
  recordPayment:     estimate 1.36M, actual 1.35M  (use 2.0M limit)

Estimates are accurate; add 50% headroom, do not double.

## Four neutral accountability registries (2026-10-15)

All bound to OperatorPrivilegesV2 at 0x1ec4a1fB4e...EF98.
All deployed with forge create --constructor-args-path.

EnergyProductionRegistry:     0x486AEa41d529148a9577d1DCE4f24ef3E956bCa7
ImmigrationProcessingRegistry: 0x4FA55c4474Fb3f1664E6c2E91EF79649984D3d72
CitizenshipReviewRegistry:     0x8c61C1Ae301c5Ee664EF15bEF959C7a459e02Df2
PublicSafetyMetricsRegistry:   0x1871aA62a3870E9BAC7c2B3161dEd7F4Df7dd3f5

Four registries, same access pattern as budget and tax:
  - Writes gated by OperatorPrivileges.isOperator
  - Reads permissionless
  - No hardcoded owner; authority rotation is a single
    addOperator/removeOperator call on the shared registry

Tests: 49 passing across the four.

## Governance contracts v2 - operator-based (2026-10-16)

Rewritten to use OperatorPrivilegesV2 at 0x1ec4a1fB4e...EF98 instead
of hardcoded msg.sender. Previous versions had no transfer path.

AccessControlGovernance:     0x540Ac52035EdB24e25A9E5e85B0a0dAC7bb5FE99
CorporateUBOControl:         0xb3dDCc239375EF3cB86C332a84eeC0d0a4d6D8d9
SovereigntyPolicyRegistry:   0xE2516746fdBf0823d9A144229b662C2B83D4Ef8a

Changes:
- AccessControlGovernance: rootGovernor removed; role grants gated by
  OperatorPrivileges.isOperator
- CorporateUBOControl: multiple UBOs per entity; aggregate ownership
  enforced <= 10000 bps; verifier must differ from recorder
- SovereigntyPolicyRegistry: supersede chain added; policies never
  deleted; revokePolicy retained for cancellation without successor

Superseded (hardcoded msg.sender, no transfer path):
  AccessControlGovernance v1: 0xC1C2630076cC8Ada5544506B38C900d3D7506e64
  CorporateUBOControl v1:     0xB4eB4B01b6e2C3e8cD092891306626dC831F82f9
  SovereigntyPolicyRegistry v1: 0xb23ef644c6696Dc9C6eCeEEd36596418ccFbE338

Tests: 30 passing.

## Integrator v4 registered as operator (2026-10-16)

BudgetAuditIntegrator v4: 0x6075F5E8cA4975094347f7D5F9F843324Bb58367

Registered via AIGovernanceMultisig (0xE696BaD9ee41affE5865344B1197C5A18dd7c7F6),
2-of-3 threshold, targeting OperatorPrivilegesV2 (0x1ec4a1fB4e...EF98).

Proposal id: 2
Signer 1 approval:   block 11923661
Signer 2 approval:   block 11923663 (auto-executed)
OperatorAdded event: 0x1ec4a1fB4e...EF98 block 11923663

Verified:
  cast call OPV2 "isOperator(address)(bool)" 0x6075F5E8...
  -> true

The budget audit trail is now fully wired. Every budget stage transition
that flows through BudgetDeliberationRegistry and then
BudgetAuditIntegrator will populate AIDecisionAudit with a permanent,
queryable record. The integrator holds operator status for that purpose
only; it cannot propose, vote, or approve budget decisions.

## AI Agent Safety Layer (2026-11-06)

Two new contracts addressing multi-agent behavioral failures:

AgentPermissionsManager:     0xFfe66D73C94C139d3082f99E9Bd3C93A48a3E72F
AIAgentBehaviorMonitorV2:    0xc712eD388BB7848A356121436d6FBFcc2E793a01

Both bound to OperatorPrivilegesV2 at 0x1ec4a1fB4e...EF98.

1. AgentPermissionsManager
   - Hard rate limits per agent (per-tx and per-24h).
   - validateAction() reverts if exceeded.
   - Prevents runaway state changes (arson/theft equivalents).

2. AIAgentBehaviorMonitorV2
   - recordAction() tracks liveness (7-day dormancy threshold).
   - recordViolation() auto-freezes agent after configured strikes.
   - Operators can manually freeze/unfreeze.

Combined with GovernedActionGate (N-of-M approvals) and AIDecisionAudit
(immutable reasoning log), the stack enforces safety at the contract
layer, not the prompt layer.

## Reporting & Naval Registries (2026-11-06)

TakedownReportRegistry: 0x56381C5aFd9Fe799F766a3C3df04B944EB707e85
NavalVesselRegistry:    0xBBfe9Aa9E5EA7bfF348156742AdC05094D66c50F

Both bound to OperatorPrivilegesV2 at 0x1ec4a1fB4e...EF98.

TakedownReportRegistry:
- Two-operator resolution for takedowns
- External filing tracking (registrar/platform/case number)
- 27 tests

NavalVesselRegistry:
- Large ships unlock bedroom, galley, armory, cargo
- Small ships cargo only
- Actions (sleep, cook, craft, deposit) gated by room status
- 8 tests

## Game & Industry Registries (2026-11-06)

WorkerDeploymentRegistry:          0xC9ce1B410F3f606c8bd06d6282Ba5C932f7235Af
PropertyMaintenanceRegistry:       0xAe9eAd1fE35d48458b0D303C571577EcA1CbE5d4
AIContentProvenanceRegistry:       0xA33b60D5cA4d9c36199DBa362D0be8578A4bf824
SecurityIncidentResponseRegistryV2:0xB1C5BA39fDDc1Db645F4212D18E2f07D838c7771
HardwareAllocationRegistry:        0xfBF2bBA3F68cc2b7AD4c524C46E24eA9C2ed547d

All bound to OperatorPrivilegesV2 at 0x1ec4a1fB4e...EF98.

WorkerDeploymentRegistry:
- Prevents NPC vanishing. Unassigned workers remain queryable on-chain.

PropertyMaintenanceRegistry:
- Community dirty-zone reporting. 3 reports flags a property for operator review.

AIContentProvenanceRegistry:
- Tracks AI vs human-made assets. Requires independent operator verification.

SecurityIncidentResponseRegistryV2:
- Incident lifecycle tracking (Reported -> Investigating -> Contained -> Resolved).

HardwareAllocationRegistry:
- Tracks manufacturing vs distribution to prevent hoarding and scalping.

## Dynamic Fleet Compliance (2026-11-07)

DynamicFleetComplianceRegistry: 0x2b1E220bE3B6351CE38F80B04186E917732034bB
Constructor: OperatorPrivilegesV2 = 0x1ec4a1fB4e8D297DE39b3995Bcbbd8c5e7fcEF98

Source-verified on Etherscan.
Dynamic caps prevent arbitrary fleet limits while ensuring rider compliance.

## Agent Telemetry Registry (2026-11-07)

AgentTelemetryRegistry: 0x361F1C7415c9c7d4c7Ace1403EA5833F78F118a1
Constructor: OperatorPrivilegesV2 = 0x1ec4a1fB4e8D297DE39b3995Bcbbd8c5e7fcEF98

Source-verified on Etherscan.

Bridges off-chain JavaScript logs (agentPerformance.js) directly to the blockchain.
Every time an AI agent or system persona performs a task, the metrics hash, status, and timestamp are permanently recorded on-chain.

Event confirmed:
Tx: 0xf0359b6cefc7ee9191b1a381c0c0a546aa5d095b8989e74eadaadf28fc88298c
Record ID: 1
Agent: machiavelli-agent
Status: success

## Environmental Governance Contracts (2026-11-08)

ExtractivePermitRegistry: 0xa6f1f6822be5F0e2cC96dd9877C7ED0cBB73eF43
EnvironmentalBondEscrow:  0xFb4a4064a561AEBb010d3908023B014Eb0bb9F31

Both source-verified on Sepolia. Bound to OperatorPrivilegesV2.

1. ExtractivePermitRegistry
- Immutably records the issuing officer for every mining/extractive permit.
- Prevents anonymous approval of environmental destruction.
- Public can query who signed the permit for a specific location.

2. EnvironmentalBondEscrow
- Holds financial bonds from extractive companies.
- If disaster occurs (landslide, flood), operator triggers forfeit.
- Funds bypass government and go directly to CommunityFund (Multisig).
- Protects vulnerable communities from corporate negligence.

## Crimson Desert Gameplay Mechanics (2026-11-08)

Five new registries deployed to Sepolia, all verified and bound to OperatorPrivilegesV2:

1. RoyalCourtRegistry: 0xFdcF9bC14B537be5ee6b3A776D06B78Be72CD6Fd
   - Throne room petitions and dispatch missions.

2. MarriageRegistry: 0x078fD895Ad387C8058975cA93D48dB2B1072229e
   - Character marriage proposals and Queen crowning.

3. GameplayQAOracle: 0x64D6be518AF45c378e8e1A1A43dAdEF7c7DcB9eA
   - Player bug reporting and dev patch tracking.

4. ShipAutoPilotRegistry: 0x88c55cEE0d6eC4e4EDD7C0Fe7730082F2754A0dB
   - Auto-pilot destination setting for naval travel.

5. BarberRegistry: 0x6637Cf561A0357435B9C3a0231974169Fd173Daa
   - Character haircut styles and applications.

Tests: 6 passing across all gameplay modules.

## Authenticity Oracle (2026-11-08)

AuthenticityOracle: 0x25dDDbb840e485910e42Aa76ae70387F240315Db
Constructor: OperatorPrivilegesV2 = 0x1ec4a1fB4e8D297DE39b3995Bcbbd8c5e7fcEF98

Source-verified on Sepolia.

Immutable proof of creation for original works (games, code, art).
Prevents AI-generated clones from claiming prior art by recording 
the keccak256 hash of the build on-chain. First to register wins the timestamp.

## Foreign Aid & Civic Sovereignty Layer (2026-11-09)

1. AidProjectRegistry: 0x88D46705F2b1517754C9B6D20EB05a8014a92e6A
2. LocalMaintenanceTrainingRegistry: 0xd7203647dCC841e11931e594eff97fF34548abE6
3. MilestoneMaintenanceEscrow: 0x6710bE1cc0B064Ea9116d7Eb14650765eaB6D653
4. CivicSovereigntyRegistry: 0x0384dDA16EDa64B84683d6F262583314A3F0b91F

All bound to OperatorPrivilegesV2 (0x1ec4a1fB4e...EF98).
Tests: 8 passing across both modules.

- AidProjectRegistry tracks donor funds and local operators.
- LocalMaintenanceTrainingRegistry prevents the dependency trap by requiring verifiable education.
- MilestoneMaintenanceEscrow releases funds ONLY IF operator is certified and submits maintenance proof.
- CivicSovereigntyRegistry tracks on-chain citizen identity and Civic Score.

## Societal Contribution & AI Veto Layer (2026-11-09)

1. SocietalContributionRegistry: 0x64aAfE0C0338fd139a28e168278B58d27c30280f
   - Tracks objective civic contributions (Caregiving, Civic Duty, Skill Building) linked to the CivicSovereigntyRegistry.

2. AIVetoPowerRegistry: 0xA5C0aA609dc54CeD05e84D065731f94669a499A8
   - Enforces human-in-the-loop on AI actions.
   - AI agents can only PROPOSE destructive actions (e.g., firing, slashing funds).
   - Human operators MUST approve or veto the proposal. AI cannot self-approve.

All bound to OperatorPrivilegesV2 (0x1ec4a1fB4e...EF98).

## Compliance, NGO Impact, and AI Hive Mind (2026-11-09)

1. SanctionsComplianceRegistry: 0x98f52FDe18dE933698597451BaDD30b3131f302f
   - On-chain flagging of high-risk wallets (hashed for privacy).
   - Proactive defense against regulatory penalties (e.g., FinCEN/MEXC).

2. ImpactBondEscrow: 0xDd0C8FD930175e1FcF6E0403C0755D702865A072
   - Performance-based NGO funding.
   - Funds are strictly released only upon verified proof of impact (e.g., river cleanup).

3. AIHiveMindRegistry: 0xf7647Df7E899A82eF5fa7C5f53a1CAC8Ac7461eB
   - Shared state for AI agents.
   - AI can propose code upgrades, but human operators must execute them (prevents malicious injections).

All bound to OperatorPrivilegesV2 (0x1ec4a1fB4e...EF98).

## IT Service Request Registry (2026-11-09)

ITServiceRequestRegistry: 0x9a8a5CAc32eCF1c88fb4C9DbFA8906b960334C70
Constructor: OperatorPrivilegesV2 = 0x1ec4a1fB4e8D297DE39b3995Bcbbd8c5e7fcEF98

Source-verified on Sepolia.
Tracks IT incidents and service requests immutably.
Operators can assign and resolve tickets with cryptographic proof.

Multisig Registration:
Proposal #3 executed on AIGovernanceMultisig (0xE696...c7F6).
isOperator(0x9a8a...) == true.

## PrivacyPreservingKYCRegistry (2026-11-09)

Contract: 0xbeb3DF050bd4B1CF7AED48397E4FE34D163C8D5A
Constructor: OperatorPrivilegesV2 = 0x1ec4a1fB4e8D297DE39b3995Bcbbd8c5e7fcEF98
Deployment transaction: 0xc462d042287bf3aae52100bc46911c75ed08bf42254bbd9e0619858be3871561

Deployment reported successful by forge create.
Tests: 6 passed, 0 failed.
Explorer source verification:
- Etherscan Sepolia: Pass - Verified.
- Sourcify: submitted; final result not yet confirmed.
- Explorer: https://sepolia.etherscan.io/address/0xbeb3DF050bd4B1CF7AED48397E4FE34D163C8D5A#code
- Source verification is not a security audit.

Access control:
- Writes check the caller's operator status through OperatorPrivilegesV2.
- Contract's own operator status returned false.
- No multisig registration for this contract is confirmed.
- Self-registration is not required by the current implementation.

Implementation limitations:
- Stores a proof hash; does not verify a zero-knowledge proof.
- Current attestation fields can be overwritten.
- Events log changes; no append-only attestation version store exists.
- Free-text reasons are public and must not contain sensitive information.
- Appeals are permissionless and repeatable.
- resolveAppeal does not require an existing open appeal.


## PrivacyPreservingKYCRegistryV2 (2026-11-09)

Contract: 0x7A35573Ae35E5D7D7A3849015bbc2f2b7b65dAfe
Constructor: OperatorPrivilegesV2 = 0x1ec4a1fB4e8D297DE39b3995Bcbbd8c5e7fcEF98
Deployment transaction: 0x41fe2b88b8d67ec160ed077c5be507831f2f4de97623604beeb72ab41d6445c3

Deployment reported successful by forge create.
Tests: 8 passed, 0 failed.
Explorer source verification:
- Etherscan Sepolia: Pass - Verified.
- Sourcify: submitted; final result not yet confirmed.
- Explorer: https://sepolia.etherscan.io/address/0x7A35573Ae35E5D7D7A3849015bbc2f2b7b65dAfe#code
- Source verification is not a security audit.

Access control:
- Writes check the caller's operator status through OperatorPrivilegesV2.
- No multisig registration required for this contract.
- Self-registration is not required by the current implementation.

V2 improvements over V1:
- Append-only attestation history (versions[]).
- Tracked appeal lifecycle (Open / Resolved).
- One open appeal per subject hash.
- resolveAppeal requires an existing open appeal.
- bytes32 reasonHash instead of free-text reason.

Implementation limitations:
- Stores a proof hash; does not verify a zero-knowledge proof.
- Events log changes; no append-only attestation version store beyond versions[].
- reasonHash is opaque; off-chain mapping needed for human-readable reasons.
- Appeals are permissionless but rate-limited by one-open-appeal rule.


## CapacityAllocationRegistry (2026-11-09)

Contract: 0xc5F019bDfd3249Ee9536dF221e9176450c04570A
Constructor: OperatorPrivilegesV2 = 0x1ec4a1fB4e8D297DE39b3995Bcbbd8c5e7fcEF98
Deployment transaction: 0x3d4da2cf9ac70b83ce3639764cd9ff62e3972ac594dcc0bbf2aabbe736178884

Deployment reported successful by forge create.
Tests: 7 passed, 0 failed.
Explorer source verification:
- Etherscan Sepolia: Pass - Verified.
- Sourcify: submitted; final result not yet confirmed.
- Explorer: https://sepolia.etherscan.io/address/0xc5F019bDfd3249Ee9536dF221e9176450c04570A#code
- Source verification is not a security audit.

Access control:
- Writes check the caller's operator status through OperatorPrivilegesV2.
- No multisig registration required for this contract.
- Self-registration is not required by the current implementation.

Design:
- Append-only commitment history per facility hash.
- Append-only variance report history per facility hash.
- Operator-gated writes; public reads.
- No ETH transfer; pure data registry.

Use case:
- DRAM/HBM allocation transparency for memory manufacturers.
- Capacity commitments (wafer capacity, HBM vs consumer split).
- Variance reports (expected vs actual output, divergence in bps).


## ImpactBondEscrowV2 (2026-11-09)

Contract: 0xB9fc53262cf4AaE1E345a745d09f5D4F90c5573e
Constructor: OperatorPrivilegesV2 = 0x1ec4a1fB4e8D297DE39b3995Bcbbd8c5e7fcEF98
Deployment transaction: 0x17fee93e341a98b5cb9fe59a521c2bc6b10f9f1408000ab789a0361932c7649a

Deployment reported successful by forge create.
Tests: 6 passed, 0 failed.
Explorer source verification:
- Etherscan Sepolia: Pass - Verified.
- Sourcify: submitted; final result not yet confirmed.
- Explorer: https://sepolia.etherscan.io/address/0xB9fc53262cf4AaE1E345a745d09f5D4F90c5573e#code
- Source verification is not a security audit.

Access control:
- Writes check the caller's operator status through OperatorPrivilegesV2.
- No multisig registration required for this contract.
- Self-registration is not required by the current implementation.

V2 improvements over V1:
- Pull-based withdrawal (no push-based call in state-changing function).
- CEI pattern (state before external call).
- nonReentrant modifier first in modifier list.
- pendingWithdrawals mapping (credit before finalize).
- No external call inside state-changing function.

Use case:
- Performance-based NGO funding with verifiable impact.
- Funds released only upon verified proof of impact.
- Withdrawal pattern prevents reentrancy and gas griefing.


## EnvironmentalBondEscrowV2 (2026-11-09)

Contract: 0xDB3E6b6BbF011fd04Aaa24bcCDC41Af3004a0d6a
Constructor: OperatorPrivilegesV2 = 0x1ec4a1fB4e8D297DE39b3995Bcbbd8c5e7fcEF98
             communityFund = 0xE696BaD9ee41affE5865344B1197C5A18dd7c7F6
Deployment transaction: 0x67b22bbcd65f3877cce5ac7c8c07b2a82a97336cdc87ad000261b40db67ca84b

Deployment reported successful by forge create.
Tests: 3 passed, 0 failed.
Explorer source verification:
- Etherscan Sepolia: Pass - Verified.
- Sourcify: submitted; final result not yet confirmed.
- Source verification is not a security audit.

V2 improvements over V1:
- Pull-based withdrawal for company refund (no push-based call to user-controlled address).
- CEI pattern (state before external call).
- nonReentrant modifier first in modifier list.
- pendingWithdrawals mapping (credit before finalize).
- Company address recorded at deposit time, not operator-specified at release.
- communityFund remains push-based (immutable, trusted multisig).

## MilestoneMaintenanceEscrowV2 (2026-11-09)

Contract: 0x857723B9E415a2ca575d47De37815E3a8e0468C6
Constructor: OperatorPrivilegesV2 = 0x1ec4a1fB4e8D297DE39b3995Bcbbd8c5e7fcEF98
             trainingRegistry = 0xd7203647dCC841e11931e594eff97fF34548abE6
Deployment transaction: 0x1421b2b1e0c171012c3e686ecf0dc8f6d9e0283e19e0ff6445a29f86b186342c

Deployment reported successful by forge create.
Tests: 3 passed, 0 failed.
Explorer source verification:
- Etherscan Sepolia: Pass - Verified.
- Sourcify: submitted; final result not yet confirmed.
- Source verification is not a security audit.

V2 improvements over V1:
- Pull-based withdrawal for operator release and donor refund (no push-based call to user-controlled address).
- CEI pattern (state before external call).
- nonReentrant modifier first in modifier list.
- pendingWithdrawals mapping (credit before finalize).
- Donor and localOperator recorded at deposit time, not operator-specified at release/refund.


## PublicProjectMilestoneEscrow (2026-11-16)

Contract: 0x9d306f003F61e178CeFB5eC0d8eFF6331c6CfA23
Constructor: OperatorPrivilegesV2 = 0x1ec4a1fB4e8D297DE39b3995Bcbbd8c5e7fcEF98
Deployment transaction: 0x098cfd92f99185de1603ff283ebaf09cb10bcad4114599a3f23fe7477bd89a56

Deployment reported successful by forge create.
Tests: 6 passed, 0 failed.
Explorer source verification:
- Etherscan Sepolia: Pass - Verified (GUID: sywmhhjht7v93yyntkmfb18kb52zj6mufxx74chbcynqn7aag7)
- Sourcify: Submitted (Job ID: 512931d0-6757-4795-a6b7-b04c6268f654)

Access control:
- Writes check the caller's operator status through OperatorPrivilegesV2.
- No multisig registration required for this contract.
- Self-registration is not required by the current implementation.

Use case:
- Public infrastructure project escrow with phase-based fund release.
- Donor funds project, operator adds milestones, submits proof, verifies, and releases funds per milestone.
- Pull-based withdrawal for donor; cancel refunds all unreleased funds.

## QuadraticFundingTreasury (2026-11-16)

Contract: 0xA48B9f782D905e83A9eD1995A25463FcB9b7F5f5
Constructor: OperatorPrivilegesV2 = 0x1ec4a1fB4e8D297DE39b3995Bcbbd8c5e7fcEF98
Deployment transaction: 0xf292ada3ba8936a5b56d5fc615687e118da3af0e653f1e9ec3651b8281ed8398

Deployment reported successful by forge create.
Tests: 6 passed, 0 failed.
Explorer source verification:
- Etherscan Sepolia: Pass - Verified (GUID: vm9jqh6hfnd96eqfi3jfzm2mqgnkvdet89aika3mg8jze9mwm8)
- Sourcify: Submitted (Job ID: 14a74ea6-b1b7-4920-b3b2-7ccc28488eb9)

Access control:
- startRound and finalizeRound are operator-gated via OperatorPrivilegesV2.
- registerProject and contribute are permissionless.
- No multisig registration required for this contract.

Use case:
- Public goods funding pool with quadratic-style matching.
- Matching pool funded by anyone; operator starts/finalizes rounds.
- Project owners register, contributors donate, matching distributed per project.
- Pull-based withdrawal for project owners; CEI pattern throughout.

Limitation:
- Matching formula is a simplified on-chain proxy (contributionCount-based),
  not exact Gitcoin-style quadratic formula (which requires off-chain indexer).
## ReputationTimelockGovernor (Contract #4)
- Network: Sepolia
- Contract: 0x4ECe62D25006f6a789067bb5c38c6dd83dD1Ea22
- Tx: 0xec484b68cce664e8171d89a50f5bc53ab16d6fe0a82c7e7a75720fce2db6b208
- Deployer: 0x6bDf6D887038AB97957c2f57d05eDd0eb338589A
- Constructor binding: OperatorPrivilegesV2 at 0x1ec4a1fB4e8D297DE39b3995Bcbbd8c5e7fcEF98, timelock delay 3600s
- Tests: 6 passed, 0 failed
- Etherscan verification: Verified (GUID alhikwssalj1xcirfti8zt2mjcgcungpkyr7dy2cqmvmimabf2)
- Sourcify job: b584e625-cd81-4631-b030-847b175d2fac
## PublicProjectMilestoneEscrow (Contract #5)
- Network: Sepolia
- Contract: 0x620d31743ca4D209714070Ab3f0036aD987F7189
- Tx: 0x0fcf61e384545a47005b6f39038acfdce8c7b9ca09a0a137d2c3c6a24efdf1e8
- Deployer: 0x6bDf6D887038AB97957c2f57d05eDd0eb338589A
- Constructor binding: OperatorPrivilegesV2 at 0x1ec4a1fB4e8D297DE39b3995Bcbbd8c5e7fcEF98
- Tests: 6 passed, 0 failed
- Etherscan verification: Already verified
- Sourcify job: b891bdc4-b8b2-4b7e-bb68-7022ec4ff601
## DisasterAidDistributionRegistry (Contract #6)
- Network: Sepolia
- Contract: 0xf3e870fceCe07A9010800D125856e065D062b08e
- Tx: 0xadf0206db72c7ad221c90303b9669564197444623945b0f05844cee8c0789e7d
- Deployer: 0x6bDf6D887038AB97957c2f57d05eDd0eb338589A
- Constructor binding: OperatorPrivilegesV2 at 0x1ec4a1fB4e8D297DE39b3995Bcbbd8c5e7fcEF98
- Tests: 6 passed, 0 failed
- Commit: af065a8dd
- Etherscan verification: Verified (GUID hhur6j8smtztuhz3fymzf6xkn32zij6jvwyan1mpd5tq5ewimt)
- Sourcify job: 7b155e52-a641-496f-b133-20d207f3df5c
## GTACharacterRegistry
- Network: Sepolia
- Contract: 0x4e0d9AC530043B86cB3e87D93da827aC62CDB184
- Tx: 0x3d9b0748c6ebdf3531b2000a711ba50cdc89fa590590ea25994962d3692e0187
- Deployer: 0x6bDf6D887038AB97957c2f57d05eDd0eb338589A
- Constructor binding: OperatorPrivilegesV2 at 0x1ec4a1fB4e8D297DE39b3995Bcbbd8c5e7fcEF98, Governance at 0x1ec4a1fB4e8D297DE39b3995Bcbbd8c5e7fcEF98
- Tests: 6 passed, 0 failed
- Etherscan verification: Verified (GUID kruaj7gntwexpscxitf5tnhp2xfuj4yprinanltjiy6wugwebz)
- Sourcify job: e76eb414-1eb9-4a3f-808d-b43876a8e498
## ExecutiveManagementRegistry
- Network: Sepolia
- Contract: 0xA8c01f7716C21E72a63eaf8ac49966DD36e7C807
- Tx: 0xc36bd32db13cf47acd6a75d754922597c7b926590be3e4eea2ac7e0fe97536c4
- Deployer: 0x6bDf6D887038AB97957c2f57d05eDd0eb338589A
- Constructor binding: OperatorPrivilegesV2 at 0x1ec4a1fB4e8D297DE39b3995Bcbbd8c5e7fcEF98
- Tests: 6 passed, 0 failed
- Commit: a734731e8
- Etherscan verification: Verified (GUID dt4cyaeaqmeadnunhdqczig4aeemjwtqdhhdnerjmjhkrnkwwv)
- Sourcify job: aab6ec86-a73c-40a8-80b1-8ea4e7f9f95e

## ImpactRevenueSharePool
- Network: Sepolia
- Contract: 0x9135023cEcF5b59C816631Bc17036E172091EeC6
- Tx: 0x35432ea15b8c553fd74202a4023a9e84deaf29cabc906ce3e669808d0907fcfc
- Deployer: 0x6bDf6D887038AB97957c2f57d05eDd0eb338589A
- Constructor binding: OperatorPrivilegesV2 at 0x1ec4a1fB4e8D297DE39b3995Bcbbd8c5e7fcEF98
- Tests: 6 passed, 0 failed
- Commit: e5a1ef808
- Etherscan verification: Verified (GUID tncf7zni8xxfkcyvatyluwdkfvwwkrg9y5k3iwabtbbnvb352j)
- Sourcify job: 5ee25ddd-acb3-47ed-a4b0-201d41fe4889

## WhistleblowerProtectionRegistry
- Network: Sepolia
- Contract: [ADDRESS]
- Tx: [TX_HASH]
- Deployer: 0x6bDf6D887038AB97957c2f57d05eDd0eb338589A
- Tests: [X] passed, 0 failed
- Verification: pending

## Tech Council, Whistleblower, and Infrastructure Breaker (2026-11-22)

1. TechCouncilGovernance: 0x3bAf81214A8318085Ee58df68691b70ad38f8dF9
   - Meritocratic voting based on verifiable proof-of-work, not political appointment.
   - Answers the flawed composition of NAIC (EO 131).

2. WhistleblowerProtectionRegistry: 0xa31D788AD00902Ffb8cA2d4e709B117ECC841e6b
   - Merkle root: 0xc559cb3b8754e04ebc7d4386792b41f9e016c75ee1580a14f4a1025a550cf060
   - Protects anonymous sources using zero-knowledge proofs.

3. InfrastructureCircuitBreaker: 0xFd980DF1CB47c6fCCbBD500E677FF6EBeB8FE759
   - Emergency halt for critical infrastructure.
   - Refactored to use OperatorPrivileges (no hardcoded owner).

## Anonymous Ballot Shield (2026-11-22)

AnonymousBallotShield: 0xB989B73141cAC1c93589703622567e7FFE7Be251
Constructor: OperatorPrivilegesV2 = 0x1ec4a1fB4e8D297DE39b3995Bcbbd8c5e7fcEF98

Source-verified on Sepolia.

Commit-Reveal Voting System:
- Voters commit a hash of their vote (prevents vote buying).
- After the deadline, voters reveal their vote with a secret salt.
- If the hash doesn't match, the vote is rejected.
- Used for anonymous governance and whistleblower protection.

## Proof of Human, AI Guardian, and Pure Search (2026-11-23)

1. HumanProvenanceRegistry: 0xF45139F0944Bf994242EE0cFC0e539c3a86094d1
   - On-chain verification for human-made content (anti-AI deepfakes).
   - Requires user to be registered in CivicSovereigntyRegistry.

2. AIAgentGuardianRegistry: 0xEE3fD13ab83e2bB8Acd35ec418652f966593df31
   - Enforces "On Behalf Of" logic for AI agents.
   - AI agents cannot execute critical actions without Human Guardian approval.
   - Daily quotas and instant revocation supported.

3. DecentralizedSearchIndex: 0x93806144477F9f13C37a3452867C0c44C5ca29f2
   - Human-curated search index with zero AI summaries.
   - Directly answers the demand for "Non-AI Google".

## Verification & Address Notes (2026-11-23)
- AIAgentGuardianRegistry: Verified on Sepolia Etherscan (primary deploy: 0xEE3fD13ab83e2bB8Acd35ec418652f966593df31; also observed verified at 0xca46C86F4127315573D108b0Dc08a2b1aA9a4ADE).
- HumanProvenanceRegistry (0xF45139F0944Bf994242EE0cFC0e539c3a86094d1): Submitted to Etherscan (GUID: xtgqkvtltq5q2m9xdg6bu4kjghgbw3zxntxgcnvq1hyzzz16kv) and Sourcify (Job: 8e798d80-017e-4b23-a59e-8c743262a6c0); check explorer tab once queue clears.
- DecentralizedSearchIndex (0x93806144477F9f13C37a3452867C0c44C5ca29f2): Submitted to Etherscan (GUID: vtgi1iceghpwdqxeghvdgxhlugcjfhawtumnj9zmqdf9ed2qum) and Sourcify (Job: c1e88446-f283-4b22-ae87-1c45583d06bb); check explorer tab once queue clears.

## Meritocratic Hiring & Tier Escalation (2026-11-23)

1. MeritocraticHiringRegistry: 0x8109684a05d917dd560B58F4EBCBc2c5092124C8
   - Blind hiring based on cryptographic proof of skills.
   - Eliminates the backer system: no credentials = auto-rejected on-chain.
   - Employers cannot bypass qualification checks.

2. TierEscalationRegistry: 0x33d50C48CF116d99a803FB038802588C75511E45
   - Enforces Lean Six Sigma escalation gates for AI support.
   - Tier 1 tickets: AI can handle unlimited attempts.
   - Tier 2 tickets: MAX 3 AI attempts, then MANDATORY human escalation.
   - Flags "Critical Defect" if AI closes Tier 2 below satisfaction threshold.
