// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";

import "../../src/OperatorPrivileges.sol";
import "../../src/sectors/civic-lgu/ProcurementTransparencyRegistry.sol";
import "../../src/pifdaf/modules/FloodControlAccountabilityRegistry.sol";

contract FloodControlAccountabilityRegistryTest is Test {
    OperatorPrivileges privileges;
    ProcurementTransparencyRegistry procurement;
    FloodControlAccountabilityRegistry registry;

    bytes32 contractorId = keccak256("contractor-001");
    bytes32 projectId = keccak256("flood-project-001");
    bytes32 secondProjectId = keccak256("flood-project-002");

    bytes32 recordA = keccak256("evidence-A");
    bytes32 recordB = keccak256("evidence-B");

    function setUp() public {
        privileges = new OperatorPrivileges();


        procurement =
            new ProcurementTransparencyRegistry(address(privileges));

        procurement.registerContractor(
            contractorId,
            "ABC Construction",
            "SEC-12345",
            true
        );

        procurement.registerProject(
            projectId,
            contractorId,
            "DPWH",
            "Flood control project",
            "Marikina",
            100_000_000,
            uint64(block.timestamp)
        );

        procurement.registerProject(
            secondProjectId,
            contractorId,
            "DPWH",
            "Second flood control project",
            "Pasig",
            50_000_000,
            uint64(block.timestamp)
        );

        registry = new FloodControlAccountabilityRegistry(
            address(privileges),
            address(procurement)
        );
    }

    function _submit(
        bytes32 recordId,
        uint32 version,
        bytes32 supersedes
    ) internal {
        registry.submitEvidence(
            recordId,
            keccak256(abi.encode(recordId)),
            "ipfs://evidence-document",
            version,
            supersedes
        );
    }

    function testLinkEvidenceToExistingProject() public {
        _submit(recordA, 1, bytes32(0));

        registry.linkEvidenceToProject(
            recordA,
            projectId,
            FloodControlAccountabilityRegistry.EvidenceCategory.Inspection
        );

        assertTrue(registry.projectEvidenceLinked(recordA));
        assertEq(registry.evidenceProjectId(recordA), projectId);

        assertEq(
            uint256(registry.evidenceCategory(recordA)),
            uint256(
                FloodControlAccountabilityRegistry.EvidenceCategory.Inspection
            )
        );
    }

    function testRejectsUnknownProject() public {
        _submit(recordA, 1, bytes32(0));

        vm.expectRevert(
            FloodControlAccountabilityRegistry.ProjectNotFound.selector
        );

        registry.linkEvidenceToProject(
            recordA,
            keccak256("unknown-project"),
            FloodControlAccountabilityRegistry.EvidenceCategory.Contract
        );
    }

    function testRejectsUnauthorizedLinking() public {
        _submit(recordA, 1, bytes32(0));

        address outsider = address(0xB0B);

        vm.prank(outsider);

        vm.expectRevert(
            FloodControlAccountabilityRegistry.NotEvidenceSubmitter.selector
        );

        registry.linkEvidenceToProject(
            recordA,
            projectId,
            FloodControlAccountabilityRegistry.EvidenceCategory.Audit
        );
    }

    function testCorrectionMustPreserveProjectAndCategory() public {
        _submit(recordA, 1, bytes32(0));

        registry.linkEvidenceToProject(
            recordA,
            projectId,
            FloodControlAccountabilityRegistry.EvidenceCategory.Inspection
        );

        _submit(recordB, 2, recordA);

        vm.expectRevert(
            FloodControlAccountabilityRegistry.CorrectionLinkMismatch.selector
        );

        registry.linkEvidenceToProject(
            recordB,
            secondProjectId,
            FloodControlAccountabilityRegistry.EvidenceCategory.Inspection
        );
    }

    function testCorrectionPreservesOriginalProjectAndCategory() public {
        _submit(recordA, 1, bytes32(0));

        registry.linkEvidenceToProject(
            recordA,
            projectId,
            FloodControlAccountabilityRegistry.EvidenceCategory.Inspection
        );

        _submit(recordB, 2, recordA);

        registry.linkEvidenceToProject(
            recordB,
            projectId,
            FloodControlAccountabilityRegistry.EvidenceCategory.Inspection
        );

        assertEq(registry.evidenceProjectId(recordA), projectId);
        assertEq(registry.evidenceProjectId(recordB), projectId);

        assertTrue(registry.projectEvidenceLinked(recordA));
        assertTrue(registry.projectEvidenceLinked(recordB));

        assertEq(
            uint256(registry.evidenceCategory(recordB)),
            uint256(
                FloodControlAccountabilityRegistry.EvidenceCategory.Inspection
            )
        );
    }

    function testCannotLinkSameEvidenceTwice() public {
        _submit(recordA, 1, bytes32(0));

        registry.linkEvidenceToProject(
            recordA,
            projectId,
            FloodControlAccountabilityRegistry.EvidenceCategory.Audit
        );

        vm.expectRevert(
            FloodControlAccountabilityRegistry.EvidenceAlreadyLinked.selector
        );

        registry.linkEvidenceToProject(
            recordA,
            projectId,
            FloodControlAccountabilityRegistry.EvidenceCategory.Audit
        );
    }

    function testCannotLinkSupersededEvidence() public {
        // Submit the original record, then supersede it before linking.
        _submit(recordA, 1, bytes32(0));
        _submit(recordB, 2, recordA);

        vm.expectRevert(
            FloodControlAccountabilityRegistry
                .SupersededEvidenceCannotBeLinked.selector
        );

        registry.linkEvidenceToProject(
            recordA,
            projectId,
            FloodControlAccountabilityRegistry.EvidenceCategory.Inspection
        );
    }

    function testCannotLinkChallengedEvidence() public {
        _submit(recordA, 1, bytes32(0));

        registry.challengeEvidence(recordA);

        vm.expectRevert(
            FloodControlAccountabilityRegistry
                .ChallengedEvidenceCannotBeLinked.selector
        );

        registry.linkEvidenceToProject(
            recordA,
            projectId,
            FloodControlAccountabilityRegistry.EvidenceCategory.Audit
        );
    }

    function testLinkedEvidenceBecomesNonCurrentAfterCorrection() public {
        _submit(recordA, 1, bytes32(0));

        registry.linkEvidenceToProject(
            recordA,
            projectId,
            FloodControlAccountabilityRegistry.EvidenceCategory.Inspection
        );

        assertTrue(registry.isCurrentProjectEvidence(recordA));

        _submit(recordB, 2, recordA);

        registry.linkEvidenceToProject(
            recordB,
            projectId,
            FloodControlAccountabilityRegistry.EvidenceCategory.Inspection
        );

        assertFalse(registry.isCurrentProjectEvidence(recordA));
        assertTrue(registry.isCurrentProjectEvidence(recordB));

        // Historical association remains available.
        assertTrue(registry.projectEvidenceLinked(recordA));
        assertTrue(registry.projectEvidenceLinked(recordB));
    }

    function testChallengeMakesLinkedEvidenceNonCurrent() public {
        _submit(recordA, 1, bytes32(0));

        registry.linkEvidenceToProject(
            recordA,
            projectId,
            FloodControlAccountabilityRegistry.EvidenceCategory.Audit
        );

        assertTrue(registry.isCurrentProjectEvidence(recordA));

        registry.challengeEvidence(recordA);

        assertFalse(registry.isCurrentProjectEvidence(recordA));
        assertTrue(registry.projectEvidenceLinked(recordA));
    }

}
