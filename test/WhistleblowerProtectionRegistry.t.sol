// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../contracts/WhistleblowerProtectionRegistry.sol";

contract WhistleblowerProtectionRegistryTest is Test {
    WhistleblowerProtectionRegistry registry;
    bytes32 merkleRoot;
    bytes32[] proof;
    bytes32 nullifier;
    bytes32 evidenceHash;

    function setUp() public {
        bytes32 leaf1 = keccak256(abi.encodePacked(address(this)));
        bytes32 leaf2 = keccak256(abi.encodePacked(address(0x1234)));
        bytes32[2] memory sortedLeaves = leaf1 < leaf2 ? [leaf1, leaf2] : [leaf2, leaf1];
        merkleRoot = keccak256(abi.encodePacked(sortedLeaves[0], sortedLeaves[1]));
        registry = new WhistleblowerProtectionRegistry(merkleRoot);
        proof = new bytes32[](1);
        proof[0] = sortedLeaves[1];
        nullifier = keccak256(abi.encodePacked("nullifier-1"));
        evidenceHash = keccak256(abi.encodePacked("evidence-1"));
    }

    function testSubmitReport() public {
        registry.submitReport(proof, nullifier, evidenceHash);
        assertTrue(registry.usedNullifiers(nullifier));
    }

    function testDoubleReportFails() public {
        registry.submitReport(proof, nullifier, evidenceHash);
        vm.expectRevert("Nullifier already used");
        registry.submitReport(proof, nullifier, evidenceHash);
    }

    function testInvalidProofFails() public {
        bytes32[] memory badProof = new bytes32[](1);
        badProof[0] = keccak256(abi.encodePacked("bad-proof"));
        vm.expectRevert("Invalid proof");
        registry.submitReport(badProof, nullifier, evidenceHash);
    }

    function testUpdateMerkleRoot() public {
        bytes32 newRoot = keccak256(abi.encodePacked("new-root"));
        registry.updateMerkleRoot(newRoot);
        assertEq(registry.merkleRoot(), newRoot);
    }
}
