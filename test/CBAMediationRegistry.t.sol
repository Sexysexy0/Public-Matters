// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "../src/OperatorPrivilegesV2.sol";
import "../src/CBAMediationRegistry.sol";

interface Vm {
    function warp(uint256) external;
    function prank(address) external;
    function expectRevert(bytes4) external;
    function expectRevert(bytes calldata) external;
}

contract CBAMediationRegistryTest {
    Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));

    OperatorPrivilegesV2 priv;
    CBAMediationRegistry reg;

    bytes32 constant CASE_ID = keccak256("CBA-MULTI-PLANT-2026");
    bytes32 constant INITIAL_TERMS = keccak256("cba-draft-v1");
    bytes32 constant MGMT_PROPOSAL = keccak256("mgmt-wage-offer-r1");
    bytes32 constant UNION_PROPOSAL = keccak256("union-wage-demand-r2");
    bytes32 constant FINAL_TERMS = keccak256("cba-ratified-final");

    function setUp() public {
        priv = new OperatorPrivilegesV2();
        reg = new CBAMediationRegistry(address(priv));
    }

    function testOpenCaseAndLogProposals() public {
        uint64 d1 = uint64(block.timestamp + 7 days);
        reg.openCase(CASE_ID, INITIAL_TERMS, d1);

        uint64 d2 = uint64(block.timestamp + 14 days);
        reg.logProposal(CASE_ID, CBAMediationRegistry.Party.Management, MGMT_PROPOSAL, d2);

        uint64 d3 = uint64(block.timestamp + 21 days);
        reg.logProposal(CASE_ID, CBAMediationRegistry.Party.Union, UNION_PROPOSAL, d3);

        CBAMediationRegistry.MediationCase memory c = reg.getCase(CASE_ID);
        require(c.roundCount == 2, "expected 2 rounds");
        require(c.status == CBAMediationRegistry.CaseStatus.Mediation, "expected Mediation status");
        require(reg.getProposalCount(CASE_ID) == 2, "expected 2 proposals");
        require(reg.getProposal(CASE_ID, 1).proposalHash == UNION_PROPOSAL, "wrong union proposal");
    }

    function testEscalateExpiredCaseAndRatify() public {
        uint64 d1 = uint64(block.timestamp + 3 days);
        reg.openCase(CASE_ID, INITIAL_TERMS, d1);

        vm.warp(block.timestamp + 3 days);
        reg.escalateExpiredCase(CASE_ID);

        CBAMediationRegistry.MediationCase memory escalatedCase = reg.getCase(CASE_ID);
        require(escalatedCase.status == CBAMediationRegistry.CaseStatus.Escalated, "expected Escalated");

        reg.ratifyCase(CASE_ID, FINAL_TERMS);
        CBAMediationRegistry.MediationCase memory ratifiedCase = reg.getCase(CASE_ID);
        require(ratifiedCase.status == CBAMediationRegistry.CaseStatus.Ratified, "expected Ratified");
        require(ratifiedCase.cbaTermsHash == FINAL_TERMS, "final terms mismatch");
    }

    function testRevertEscalateBeforeDeadline() public {
        uint64 d1 = uint64(block.timestamp + 5 days);
        reg.openCase(CASE_ID, INITIAL_TERMS, d1);

        vm.expectRevert(CBAMediationRegistry.InvalidDeadline.selector);
        reg.escalateExpiredCase(CASE_ID);
    }

    function testRevertUnauthorizedCaller() public {
        address outsider = address(0xBEEF);
        vm.prank(outsider);
        vm.expectRevert(CBAMediationRegistry.Unauthorized.selector);
        reg.openCase(CASE_ID, INITIAL_TERMS, uint64(block.timestamp + 1 days));
    }

    function testRevertDuplicateCaseId() public {
        uint64 d1 = uint64(block.timestamp + 5 days);
        reg.openCase(CASE_ID, INITIAL_TERMS, d1);

        vm.expectRevert(CBAMediationRegistry.CaseAlreadyExists.selector);
        reg.openCase(CASE_ID, INITIAL_TERMS, d1);
    }

    function testRevertProposalAfterRatification() public {
        uint64 d1 = uint64(block.timestamp + 5 days);
        reg.openCase(CASE_ID, INITIAL_TERMS, d1);
        reg.ratifyCase(CASE_ID, FINAL_TERMS);

        vm.expectRevert(
            abi.encodeWithSelector(
                CBAMediationRegistry.InvalidStatusTransition.selector,
                CBAMediationRegistry.CaseStatus.Ratified,
                CBAMediationRegistry.CaseStatus.Mediation
            )
        );
        reg.logProposal(
            CASE_ID, CBAMediationRegistry.Party.Management, MGMT_PROPOSAL, uint64(block.timestamp + 10 days)
        );
    }
}
