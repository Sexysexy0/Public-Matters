// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {QuantumShieldRegistry} from "../../src/security/QuantumShieldRegistry.sol";

contract QuantumShieldRegistryTest is Test {
    QuantumShieldRegistry public shield;

    address public admin = address(0xA1);
    address public guardian = address(0xF1);
    address public router = address(0x8a251f94D05Bf2E2B1ADc996237C9EEbB6054A3a);
    address public oldVault = address(0x101);
    address public newSafeAdmin = address(0xB2);
    address public newSafeVault = address(0x202);

    bytes32 public initialSecret = keccak256("PQ-MASTER-SECRET-2027");
    bytes32 public nextSecret = keccak256("PQ-NEXT-SECRET-2028");

    function setUp() public {
        bytes32 commit1 = keccak256(abi.encodePacked(initialSecret, newSafeAdmin, newSafeVault, uint256(1)));
        shield = new QuantumShieldRegistry(admin, guardian, router, oldVault, commit1);
    }

    function test_QuantumFreezeAndHashRotation() public {
        vm.prank(guardian);
        shield.activateQuantumFreeze("NIST_PQ_ALERT");
        assertTrue(shield.quantumFreezeActive());

        bytes32 commit2 = keccak256(abi.encodePacked(nextSecret, newSafeAdmin, newSafeVault, uint256(2)));
        shield.executeQuantumRotation(initialSecret, newSafeAdmin, newSafeVault, commit2);

        assertFalse(shield.quantumFreezeActive());
        assertEq(shield.activeQuantumSafeVault(), newSafeVault);
        assertTrue(shield.hasRole(shield.DEFAULT_ADMIN_ROLE(), newSafeAdmin));
    }

    function test_RevertOnInvalidQuantumSecret() public {
        bytes32 commit2 = keccak256(abi.encodePacked(nextSecret, newSafeAdmin, newSafeVault, uint256(2)));
        vm.expectRevert("Invalid post-quantum commitment proof");
        shield.executeQuantumRotation(keccak256("WRONG"), newSafeAdmin, newSafeVault, commit2);
    }
}
