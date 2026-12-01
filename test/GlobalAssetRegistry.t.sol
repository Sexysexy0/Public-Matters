// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/GlobalAssetRegistry.sol";

contract GlobalAssetRegistryTest is Test {
    GlobalAssetRegistry registry;

    address approver1 = address(0xA1);
    address approver2 = address(0xA2);
    address executor = address(0xE1);
    address attacker = address(0xBAD);

    bytes32 assetId = keccak256("asset-1");

    function setUp() public {
        registry = new GlobalAssetRegistry();

        registry.setEntityRoles(approver1, registry.ROLE_STEWARD());
        registry.setEntityRoles(approver2, registry.ROLE_AUDITOR());
        registry.setEntityRoles(executor, registry.ROLE_ESCROW_AGENT());

        registry.initializeAssetBrick(
            assetId,
            GlobalAssetRegistry.AssetType.RealEstate,
            608,
            address(0xBEEF),
            2,
            1_000_000
        );
    }

    function testApprovalsPersistAcrossTransactions() public {
        vm.prank(approver1);
        registry.recordTransientApproval(assetId);

        vm.prank(approver2);
        registry.recordTransientApproval(assetId);

        assertEq(registry.getTransientApprovals(assetId), 2);
    }

    function testCannotApproveTwice() public {
        vm.prank(approver1);
        registry.recordTransientApproval(assetId);

        vm.prank(approver1);
        vm.expectRevert("ALREADY_APPROVED");
        registry.recordTransientApproval(assetId);
    }

    function testCannotExecuteWithoutThreshold() public {
        vm.prank(approver1);
        registry.recordTransientApproval(assetId);

        vm.prank(executor);
        vm.expectRevert("INSUFFICIENT_APPROVALS");
        registry.validateAndExecute(assetId, address(0x1234), "");
    }

    function testOnlyEscrowAgentCanExecute() public {
        vm.prank(approver1);
        registry.recordTransientApproval(assetId);

        vm.prank(approver2);
        registry.recordTransientApproval(assetId);

        vm.prank(attacker);
        vm.expectRevert("UNAUTHORIZED_ROLE");
        registry.validateAndExecute(assetId, address(0x1234), "");
    }

    function testExecuteWithThreshold() public {
        vm.prank(approver1);
        registry.recordTransientApproval(assetId);

        vm.prank(approver2);
        registry.recordTransientApproval(assetId);

        vm.prank(executor);
        registry.validateAndExecute(assetId, address(0x1234), "");

        assertEq(registry.getTransientApprovals(assetId), 0);
    }
}
