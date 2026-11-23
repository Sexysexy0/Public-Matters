// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import "forge-std/Test.sol";
import "../src/OperatorPrivileges.sol";
import "../src/TierEscalationRegistry.sol";

contract TierEscalationRegistryTest is Test {
    OperatorPrivileges privileges;
    TierEscalationRegistry registry;

    address op = vm.addr(1);
    address humanAgent = vm.addr(2);

    bytes32 constant TICKET_ID = keccak256("TICKET-001");

    function setUp() public {
        privileges = new OperatorPrivileges();
        privileges.addOperator(op);
        registry = new TierEscalationRegistry(address(privileges));
    }

    function testAIBlockedFromTier2AfterThreeAttempts() public {
        // 1. Open Tier 2 ticket (frustrated customer)
        vm.prank(op);
        registry.openTicket(TICKET_ID, TierEscalationRegistry.Tier.TIER_2);

        // 2. AI tries 3 times
        vm.startPrank(op);
        registry.logAIAttempt(TICKET_ID);
        registry.logAIAttempt(TICKET_ID);
        
        // 3rd attempt MUST revert because Tier 2 escalation gate fires
        vm.expectRevert("AI violated escalation gate - must escalate to human");
        registry.logAIAttempt(TICKET_ID);
        vm.stopPrank();
    }

    function testHumanEscalationAndClose() public {
        vm.prank(op);
        registry.openTicket(TICKET_ID, TierEscalationRegistry.Tier.TIER_2);

        vm.prank(op);
        registry.escalateToHuman(TICKET_ID, humanAgent, "Customer frustration detected");

        vm.prank(op);
        registry.closeTicket(TICKET_ID, 95); // High satisfaction

        TierEscalationRegistry.Agent memory a = registry.getAgent(humanAgent);
        assertEq(a.humanResolutions, 1);
        assertEq(a.escalationsHandled, 1);
        assertEq(registry.totalEscalations(), 1);
    }

    function testCriticalDefectFlaggedWhenAIHandlesTier2Badly() public {
        vm.prank(op);
        registry.openTicket(TICKET_ID, TierEscalationRegistry.Tier.TIER_2);

        vm.prank(op);
        registry.logAIAttempt(TICKET_ID);

        // AI "closes" with low satisfaction (skipping escalation)
        vm.prank(op);
        vm.expectEmit(true, false, false, true);
        emit TierEscalationRegistry.CriticalDefectFlagged(TICKET_ID, 30);
        registry.closeTicket(TICKET_ID, 30);
    }

    function testTier1AIAllowedUnlimited() public {
        vm.prank(op);
        registry.openTicket(TICKET_ID, TierEscalationRegistry.Tier.TIER_1);

        vm.startPrank(op);
        // Tier 1 has no escalation gate; AI can handle repeatedly
        registry.logAIAttempt(TICKET_ID);
        registry.logAIAttempt(TICKET_ID);
        registry.logAIAttempt(TICKET_ID);
        registry.logAIAttempt(TICKET_ID);
        vm.stopPrank();

        TierEscalationRegistry.Ticket memory t = registry.getTicket(TICKET_ID);
        assertEq(t.aiAttempts, 4);
    }
}
