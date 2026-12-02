// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/LaborWagePriorityRegistry.sol";

contract LaborWagePriorityRegistryTest is Test {
    LaborWagePriorityRegistry registry;

    address attacker = address(0xBAD);
    uint256 targetDate;

    function setUp() public {
        registry = new LaborWagePriorityRegistry();
        targetDate = block.timestamp + 30 days;
    }

    function testOwnerCanCreateCommitment() public {
        uint256 id = registry.createCommitment(
            "P200 wage increase",
            "Certify the legislated wage increase as urgent",
            "Office of the President",
            targetDate
        );

        assertEq(id, 1);

        LaborWagePriorityRegistry.Commitment memory c = registry.getCommitment(1);
        assertEq(c.title, "P200 wage increase");
        assertEq(c.responsibleAgency, "Office of the President");
        assertEq(uint256(c.status), uint256(LaborWagePriorityRegistry.Status.Pending));
    }

    function testOnlyOwnerCanCreateCommitment() public {
        vm.prank(attacker);
        vm.expectRevert("Not owner");
        registry.createCommitment("Fake commitment", "Unauthorized", "Attacker", targetDate);
    }

    function testOnlyOwnerCanUpdateCommitment() public {
        registry.createCommitment("Provincial rate abolition", "Support HB 8081", "DOLE", targetDate);

        vm.prank(attacker);
        vm.expectRevert("Not owner");
        registry.updateCommitment(1, LaborWagePriorityRegistry.Status.InProgress, keccak256("evidence"));
    }

    function testUpdateCommitmentStatus() public {
        registry.createCommitment("National labor dialogue", "Convene unions and employers", "DOLE", targetDate);
        registry.updateCommitment(1, LaborWagePriorityRegistry.Status.Completed, keccak256("dialogue-report"));

        LaborWagePriorityRegistry.Commitment memory c = registry.getCommitment(1);
        assertEq(uint256(c.status), uint256(LaborWagePriorityRegistry.Status.Completed));
        assertEq(c.evidenceHash, keccak256("dialogue-report"));
    }

    function testCannotUpdateMissingCommitment() public {
        vm.expectRevert("Commitment not found");
        registry.updateCommitment(1, LaborWagePriorityRegistry.Status.InProgress, bytes32(0));
    }
}
