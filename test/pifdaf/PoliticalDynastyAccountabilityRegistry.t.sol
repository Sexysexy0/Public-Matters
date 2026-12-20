// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../../src/OperatorPrivileges.sol";
import "../../src/pifdaf/core/PIFDAFRegistryBase.sol";
import "../../src/pifdaf/modules/PoliticalDynastyAccountabilityRegistry.sol";

contract PoliticalDynastyAccountabilityRegistryTest is Test {
    OperatorPrivileges privileges;
    PoliticalDynastyAccountabilityRegistry registry;

    address reviewer = address(0xA11);
    address attestor = address(0xA22);
    address outsider = address(0xB0B);

    bytes32 officialA = keccak256("official-A");
    bytes32 officialB = keccak256("official-B");

    bytes32 evidenceA = keccak256("evidence-A");
    bytes32 evidenceB = keccak256("evidence-B");

    function setUp() public {
        privileges = new OperatorPrivileges();

        registry = new PoliticalDynastyAccountabilityRegistry(
            address(privileges)
        );

        registry.setReviewer(reviewer, true);
        registry.setAttestor(attestor, true);
    }

    function _submit(
        bytes32 recordId,
        uint32 version,
        bytes32 supersedes
    ) internal {
        registry.submitEvidence(
            recordId,
            keccak256(abi.encode(recordId)),
            "ipfs://public-evidence-reference",
            version,
            supersedes
        );
    }

    function _registerOfficials() internal {
        _submit(evidenceA, 1, bytes32(0));

        registry.registerOfficial(
            officialA,
            keccak256("identity-reference-A"),
            evidenceA
        );

        registry.registerOfficial(
            officialB,
            keccak256("identity-reference-B"),
            evidenceA
        );
    }

    function _attest(bytes32 recordId) internal {
        registry.markIntegrityChecked(recordId);

        vm.prank(reviewer);
        registry.beginReview(recordId);

        vm.prank(attestor);
        registry.attestEvidence(recordId);
    }

    function testRegisterOfficial() public {
        _submit(evidenceA, 1, bytes32(0));

        registry.registerOfficial(
            officialA,
            keccak256("identity-reference-A"),
            evidenceA
        );

        assertTrue(registry.officialExists(officialA));
        assertEq(registry.totalOfficials(), 1);
        assertTrue(registry.isCurrentOfficial(officialA));
    }

    function testRejectsDuplicateOfficial() public {
        _registerOfficials();

        vm.expectRevert(
            PoliticalDynastyAccountabilityRegistry
                .OfficialAlreadyExists.selector
        );

        registry.registerOfficial(
            officialA,
            keccak256("another-reference"),
            evidenceA
        );
    }

    function testRecordsPublicPosition() public {
        _registerOfficials();

        bytes32 positionId = keccak256("position-A");

        registry.recordPosition(
            positionId,
            officialA,
            keccak256("governor-office"),
            keccak256("province-reference"),
            100,
            200,
            evidenceA
        );

        assertTrue(registry.positionExists(positionId));
        assertTrue(registry.isCurrentPosition(positionId));
        assertEq(registry.totalPositions(), 1);
    }

    function testRejectsPositionForUnknownOfficial() public {
        _submit(evidenceA, 1, bytes32(0));

        vm.expectRevert(
            PoliticalDynastyAccountabilityRegistry.OfficialNotFound.selector
        );

        registry.recordPosition(
            keccak256("position-A"),
            officialA,
            keccak256("office"),
            keccak256("jurisdiction"),
            100,
            200,
            evidenceA
        );
    }

    function testSubmitsRelationshipClaimAsPending() public {
        _registerOfficials();

        bytes32 claimId = keccak256("relationship-A-B");

        registry.submitRelationshipClaim(
            claimId,
            officialA,
            officialB,
            PoliticalDynastyAccountabilityRegistry.RelationshipType.Sibling,
            evidenceA
        );

        assertTrue(registry.relationshipClaimExists(claimId));
        assertEq(registry.totalRelationshipClaims(), 1);

        (
            ,
            ,
            ,
            ,
            ,
            PoliticalDynastyAccountabilityRegistry.RelationshipAssessment assessment,
            ,

        ) = registry.relationshipClaims(claimId);

        assertEq(
            uint256(assessment),
            uint256(
                PoliticalDynastyAccountabilityRegistry
                    .RelationshipAssessment.Pending
            )
        );
    }

    function testRejectsSelfRelationshipClaim() public {
        _registerOfficials();

        vm.expectRevert(
            PoliticalDynastyAccountabilityRegistry.InvalidRelationship.selector
        );

        registry.submitRelationshipClaim(
            keccak256("self-claim"),
            officialA,
            officialA,
            PoliticalDynastyAccountabilityRegistry.RelationshipType.Sibling,
            evidenceA
        );
    }

    function testOnlyOperatorCanAssessRelationshipClaim() public {
        _registerOfficials();

        bytes32 claimId = keccak256("relationship-A-B");

        registry.submitRelationshipClaim(
            claimId,
            officialA,
            officialB,
            PoliticalDynastyAccountabilityRegistry.RelationshipType.Sibling,
            evidenceA
        );

        _attest(evidenceA);

        vm.prank(outsider);
        vm.expectRevert(
            PIFDAFRegistryBase.Unauthorized.selector
        );

        registry.assessRelationshipClaim(
            claimId,
            PoliticalDynastyAccountabilityRegistry
                .RelationshipAssessment.EvidenceSupported
        );
    }

    function testAssessmentRequiresAttestedEvidence() public {
        _registerOfficials();

        bytes32 claimId = keccak256("relationship-A-B");

        registry.submitRelationshipClaim(
            claimId,
            officialA,
            officialB,
            PoliticalDynastyAccountabilityRegistry.RelationshipType.Sibling,
            evidenceA
        );

        vm.expectRevert(
            PoliticalDynastyAccountabilityRegistry.EvidenceNotAttested.selector
        );

        registry.assessRelationshipClaim(
            claimId,
            PoliticalDynastyAccountabilityRegistry
                .RelationshipAssessment.EvidenceSupported
        );
    }

    function testOperatorCanAssessAttestedRelationshipClaim() public {
        _registerOfficials();

        bytes32 claimId = keccak256("relationship-A-B");

        registry.submitRelationshipClaim(
            claimId,
            officialA,
            officialB,
            PoliticalDynastyAccountabilityRegistry.RelationshipType.Sibling,
            evidenceA
        );

        _attest(evidenceA);

        registry.assessRelationshipClaim(
            claimId,
            PoliticalDynastyAccountabilityRegistry
                .RelationshipAssessment.EvidenceSupported
        );

        (
            ,
            ,
            ,
            ,
            ,
            PoliticalDynastyAccountabilityRegistry.RelationshipAssessment assessment,
            ,

        ) = registry.relationshipClaims(claimId);

        assertEq(
            uint256(assessment),
            uint256(
                PoliticalDynastyAccountabilityRegistry
                    .RelationshipAssessment.EvidenceSupported
            )
        );
    }

    function testAssessmentHistoryPreservesEveryRevision() public {
        _registerOfficials();

        bytes32 claimId = keccak256("assessment-history-A-B");

        registry.submitRelationshipClaim(
            claimId,
            officialA,
            officialB,
            PoliticalDynastyAccountabilityRegistry.RelationshipType.Sibling,
            evidenceA
        );

        _attest(evidenceA);

        registry.assessRelationshipClaim(
            claimId,
            PoliticalDynastyAccountabilityRegistry
                .RelationshipAssessment.EvidenceSupported
        );

        registry.assessRelationshipClaim(
            claimId,
            PoliticalDynastyAccountabilityRegistry
                .RelationshipAssessment.Inconclusive
        );

        assertEq(registry.assessmentRevisionCount(claimId), 2);

        PoliticalDynastyAccountabilityRegistry.AssessmentRevision memory first =
            registry.getAssessmentRevision(claimId, 1);

        assertEq(first.revision, 1);
        assertEq(
            uint256(first.previousAssessment),
            uint256(
                PoliticalDynastyAccountabilityRegistry
                    .RelationshipAssessment.Pending
            )
        );
        assertEq(
            uint256(first.newAssessment),
            uint256(
                PoliticalDynastyAccountabilityRegistry
                    .RelationshipAssessment.EvidenceSupported
            )
        );
        assertEq(first.assessedBy, address(this));

        PoliticalDynastyAccountabilityRegistry.AssessmentRevision memory second =
            registry.getAssessmentRevision(claimId, 2);

        assertEq(second.revision, 2);
        assertEq(
            uint256(second.previousAssessment),
            uint256(
                PoliticalDynastyAccountabilityRegistry
                    .RelationshipAssessment.EvidenceSupported
            )
        );
        assertEq(
            uint256(second.newAssessment),
            uint256(
                PoliticalDynastyAccountabilityRegistry
                    .RelationshipAssessment.Inconclusive
            )
        );
        assertEq(second.assessedBy, address(this));

        (
            ,
            ,
            ,
            ,
            ,
            PoliticalDynastyAccountabilityRegistry.RelationshipAssessment currentAssessment,
            ,
        ) = registry.relationshipClaims(claimId);

        assertEq(
            uint256(currentAssessment),
            uint256(
                PoliticalDynastyAccountabilityRegistry
                    .RelationshipAssessment.Inconclusive
            )
        );
    }

    function testAssessmentHistoryRejectsUnknownRevision() public {
        _registerOfficials();

        bytes32 claimId = keccak256("assessment-history-empty");

        registry.submitRelationshipClaim(
            claimId,
            officialA,
            officialB,
            PoliticalDynastyAccountabilityRegistry.RelationshipType.Sibling,
            evidenceA
        );

        vm.expectRevert(
            PIFDAFRegistryBase.InvalidRecordId.selector
        );

        registry.getAssessmentRevision(claimId, 1);
    }

    function testRecordsConcentrationIndicator() public {
        _submit(evidenceA, 1, bytes32(0));

        bytes32 indicatorId = keccak256("concentration-indicator-001");

        registry.recordConcentrationIndicator(
            indicatorId,
            keccak256("province-reference"),
            100,
            200,
            6500,
            keccak256("methodology-v1"),
            evidenceA
        );

        assertTrue(registry.concentrationIndicatorExists(indicatorId));
        assertTrue(registry.isCurrentConcentrationIndicator(indicatorId));
        assertEq(registry.totalConcentrationIndicators(), 1);
    }

    function testRejectsConcentrationValueAbove10000() public {
        _submit(evidenceA, 1, bytes32(0));

        vm.expectRevert(
            PoliticalDynastyAccountabilityRegistry
                .InvalidConcentrationValue.selector
        );

        registry.recordConcentrationIndicator(
            keccak256("indicator-invalid"),
            keccak256("province-reference"),
            100,
            200,
            10001,
            keccak256("methodology-v1"),
            evidenceA
        );
    }

    function testRejectsUnauthorizedEvidenceLinking() public {
        _submit(evidenceA, 1, bytes32(0));

        vm.prank(outsider);
        vm.expectRevert(
            PoliticalDynastyAccountabilityRegistry.NotEvidenceSubmitter.selector
        );

        registry.registerOfficial(
            officialA,
            keccak256("identity-reference-A"),
            evidenceA
        );
    }

    function testCannotUseChallengedEvidence() public {
        _submit(evidenceA, 1, bytes32(0));

        registry.challengeEvidence(evidenceA);

        vm.expectRevert(
            PoliticalDynastyAccountabilityRegistry.EvidenceNotCurrent.selector
        );

        registry.registerOfficial(
            officialA,
            keccak256("identity-reference-A"),
            evidenceA
        );
    }

    function testCannotUseSupersededEvidence() public {
        _submit(evidenceA, 1, bytes32(0));
        _submit(evidenceB, 2, evidenceA);

        vm.expectRevert(
            PoliticalDynastyAccountabilityRegistry.EvidenceNotCurrent.selector
        );

        registry.registerOfficial(
            officialA,
            keccak256("identity-reference-A"),
            evidenceA
        );
    }

    function testCorrectionMakesLinkedOfficialNonCurrent() public {
        _submit(evidenceA, 1, bytes32(0));

        registry.registerOfficial(
            officialA,
            keccak256("identity-reference-A"),
            evidenceA
        );

        assertTrue(registry.isCurrentOfficial(officialA));

        _submit(evidenceB, 2, evidenceA);

        assertFalse(registry.isCurrentOfficial(officialA));
        assertTrue(registry.officialExists(officialA));
    }

    function testCorrectionMakesLinkedPositionNonCurrent() public {
        _registerOfficials();

        bytes32 positionId = keccak256("position-cascade");

        registry.recordPosition(
            positionId,
            officialA,
            keccak256("office"),
            keccak256("jurisdiction"),
            100,
            200,
            evidenceA
        );

        assertTrue(registry.isCurrentPosition(positionId));

        _submit(evidenceB, 2, evidenceA);

        assertFalse(registry.isCurrentOfficial(officialA));
        assertFalse(registry.isCurrentPosition(positionId));
        assertTrue(registry.positionExists(positionId));
    }

    function testCorrectionMakesLinkedRelationshipClaimNonCurrent() public {
        _registerOfficials();

        bytes32 claimId = keccak256("relationship-cascade");

        registry.submitRelationshipClaim(
            claimId,
            officialA,
            officialB,
            PoliticalDynastyAccountabilityRegistry.RelationshipType.Sibling,
            evidenceA
        );

        assertTrue(registry.isCurrentRelationshipClaim(claimId));

        _submit(evidenceB, 2, evidenceA);

        assertFalse(registry.isCurrentOfficial(officialA));
        assertFalse(registry.isCurrentOfficial(officialB));
        assertFalse(registry.isCurrentRelationshipClaim(claimId));
        assertTrue(registry.relationshipClaimExists(claimId));
    }

    function testCannotRecordPositionForNonCurrentOfficial() public {
        _registerOfficials();
        _submit(evidenceB, 2, evidenceA);

        vm.expectRevert(
            PoliticalDynastyAccountabilityRegistry.EvidenceNotCurrent.selector
        );

        registry.recordPosition(
            keccak256("position-outdated-official"),
            officialA,
            keccak256("office"),
            keccak256("jurisdiction"),
            100,
            200,
            evidenceB
        );
    }

    function testCannotSubmitRelationshipClaimForNonCurrentOfficial() public {
        _registerOfficials();
        _submit(evidenceB, 2, evidenceA);

        vm.expectRevert(
            PoliticalDynastyAccountabilityRegistry.EvidenceNotCurrent.selector
        );

        registry.submitRelationshipClaim(
            keccak256("claim-outdated-official"),
            officialA,
            officialB,
            PoliticalDynastyAccountabilityRegistry.RelationshipType.Sibling,
            evidenceB
        );
    }

    function testRejectsInvalidPositionDateRange() public {
        _registerOfficials();

        vm.expectRevert(
            PoliticalDynastyAccountabilityRegistry.InvalidDateRange.selector
        );

        registry.recordPosition(
            keccak256("invalid-position"),
            officialA,
            keccak256("office"),
            keccak256("jurisdiction"),
            300,
            200,
            evidenceA
        );
    }
}
