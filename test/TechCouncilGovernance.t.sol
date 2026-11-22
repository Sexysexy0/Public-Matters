// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import "forge-std/Test.sol";
import "../src/OperatorPrivileges.sol";
import "../src/TechCouncilGovernance.sol";

contract TechCouncilGovernanceTest is Test {
    OperatorPrivileges privileges;
    TechCouncilGovernance council;
    
    address op = vm.addr(1);      // The admin/oracle verifying experts
    address dev1 = vm.addr(2);    // Expert 1
    address dev2 = vm.addr(3);    // Expert 2
    address politician = vm.addr(4); // Not an expert

    bytes32 constant POLICY_ID = keccak256("AI-Safety-Standards-2026");

    function setUp() public {
        privileges = new OperatorPrivileges();
        privileges.addOperator(op);
        council = new TechCouncilGovernance(address(privileges));
    }

    function testExpertWeightedVoting() public {
        // 1. Verify Experts (Proof of Work: Repos/Contracts)
        vm.startPrank(op);
        council.verifyExpert(dev1, keccak256("github.com/dev1"), 100); // 100 weight
        council.verifyExpert(dev2, keccak256("github.com/dev2"), 50);  // 50 weight
        council.createProposal(POLICY_ID, keccak256("IPFS-Policy-Doc"));
        vm.stopPrank();

        // 2. Dev 1 votes YES (100), Dev 2 votes NO (50)
        vm.prank(dev1);
        council.voteOnPolicy(POLICY_ID, true);
        vm.prank(dev2);
        council.voteOnPolicy(POLICY_ID, false);

        // 3. Check results
        TechCouncilGovernance.Proposal memory p = council.getProposal(POLICY_ID);
        assertEq(p.votesFor, 100);
        assertEq(p.votesAgainst, 50);
    }

    function testPoliticianCannotVote() public {
        vm.prank(politician);
        vm.expectRevert("Not a verified expert");
        council.voteOnPolicy(POLICY_ID, true);
    }

    function testOnlyOperatorCanVerify() public {
        vm.prank(dev1);
        vm.expectRevert("Not authorized operator");
        council.verifyExpert(politician, keccak256("fake-repo"), 1000);
    }
}
