// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../../src/pifdaf/core/PIFDAFRegistryBase.sol";
import "../../src/OperatorPrivileges.sol";

contract PIFDAFRegistryHarness is PIFDAFRegistryBase {
    constructor(address privileges) PIFDAFRegistryBase(privileges) {}
}

contract PIFDAFRegistryBaseTest is Test {
    OperatorPrivileges privileges;
    PIFDAFRegistryHarness registry;

    address operator = address(this);
    address outsider = address(0xB0B);
    address reviewer = address(0xBEEF);
    address attestor = address(0xA770);
    address referrer = address(0xFEE);

    bytes32 recordA = keccak256("record-A");
    bytes32 recordB = keccak256("record-B");
    bytes32 documentHash = keccak256("document-content");

    function setUp() public {
        privileges = new OperatorPrivileges();
        registry = new PIFDAFRegistryHarness(address(privileges));

        registry.setReviewer(reviewer, true);
        registry.setAttestor(attestor, true);
        registry.setReferrer(referrer, true);
    }

    function _submit(bytes32 id) internal {
        registry.submitEvidence(
            id,
            documentHash,
            "ipfs://example-document",
            1,
            bytes32(0)
        );
    }

    function testAnyoneCanSubmitEvidence() public {
        vm.prank(outsider);
        registry.submitEvidence(
            recordA,
            documentHash,
            "ipfs://document",
            1,
            bytes32(0)
        );

        assertTrue(registry.recordExists(recordA));
        assertEq(registry.totalEvidenceRecords(), 1);
    }

    function testUnauthorizedCannotMarkIntegrityChecked() public {
        _submit(recordA);

        vm.prank(outsider);
        vm.expectRevert(PIFDAFRegistryBase.Unauthorized.selector);
        registry.markIntegrityChecked(recordA);
    }

    function testCompleteEvidenceLifecycle() public {
        _submit(recordA);

        registry.markIntegrityChecked(recordA);

        vm.prank(reviewer);
        registry.beginReview(recordA);

        vm.prank(attestor);
        registry.attestEvidence(recordA);

        vm.prank(referrer);
        registry.referEvidence(recordA, keccak256("referral-001"));
        registry.recordOutcome(recordA, keccak256("outcome-001"));

        PIFDAFRegistryBase.EvidenceRecord memory record =
            registry.getEvidenceRecord(recordA);

        assertEq(
            uint256(record.status),
            uint256(PIFDAFRegistryBase.EvidenceStatus.OutcomeRecorded)
        );
    }

    function testCannotSkipLifecycleStage() public {
        _submit(recordA);

        vm.prank(attestor);
        vm.expectRevert(
            PIFDAFRegistryBase.InvalidStatusTransition.selector
        );
        registry.attestEvidence(recordA);
    }

    function testAnyoneCanChallengeEvidence() public {
        _submit(recordA);

        vm.prank(outsider);
        registry.challengeEvidence(recordA);

        PIFDAFRegistryBase.EvidenceRecord memory record =
            registry.getEvidenceRecord(recordA);

        assertEq(
            uint256(record.status),
            uint256(PIFDAFRegistryBase.EvidenceStatus.Challenged)
        );

        assertEq(record.sourceHash, documentHash);
        assertEq(record.submittedBy, operator);
    }

    function testChallengedEvidenceCanBeReferred() public {
        _submit(recordA);

        vm.prank(outsider);
        registry.challengeEvidence(recordA, keccak256("challenge-reason"));

        registry.resolveChallenge(
            recordA,
            PIFDAFRegistryBase.ChallengeResolution.Upheld,
            keccak256("resolution-002")
        );

        vm.prank(referrer);
        registry.referEvidence(recordA, keccak256("referral-002"));

        PIFDAFRegistryBase.EvidenceRecord memory record =
            registry.getEvidenceRecord(recordA);

        assertEq(
            uint256(record.status),
            uint256(PIFDAFRegistryBase.EvidenceStatus.Referred)
        );
    }

    function testCorrectionPreservesPreviousRecord() public {
        _submit(recordA);

        registry.submitEvidence(
            recordB,
            keccak256("corrected-document"),
            "ipfs://corrected-document",
            2,
            recordA
        );

        PIFDAFRegistryBase.EvidenceRecord memory original =
            registry.getEvidenceRecord(recordA);

        PIFDAFRegistryBase.EvidenceRecord memory correction =
            registry.getEvidenceRecord(recordB);

        assertEq(original.version, 1);
        assertEq(correction.version, 2);
        assertEq(correction.supersedes, recordA);
        assertTrue(registry.recordExists(recordA));
        assertTrue(registry.recordExists(recordB));
    }

    function testRejectsDuplicateRecordId() public {
        _submit(recordA);

        vm.expectRevert(
            PIFDAFRegistryBase.RecordAlreadyExists.selector
        );

        _submit(recordA);
    }

    function testRejectsCorrectionWithInvalidVersion() public {
        _submit(recordA);

        vm.expectRevert(
            PIFDAFRegistryBase.InvalidVersion.selector
        );

        registry.submitEvidence(
            recordB,
            keccak256("incorrect-version"),
            "ipfs://incorrect-version",
            3,
            recordA
        );
    }

    function testRejectsUnknownRecord() public {
        vm.expectRevert(
            PIFDAFRegistryBase.RecordNotFound.selector
        );

        registry.getEvidenceRecord(recordA);
    }

    function testRejectsSiblingCorrection() public {
        _submit(recordA);

        registry.submitEvidence(
            recordB,
            keccak256("correction-B"),
            "ipfs://correction-B",
            2,
            recordA
        );

        bytes32 recordC = keccak256("record-C");

        vm.expectRevert(
            PIFDAFRegistryBase.SupersededRecordNotLatest.selector
        );

        registry.submitEvidence(
            recordC,
            keccak256("correction-C"),
            "ipfs://correction-C",
            2,
            recordA
        );

        assertEq(registry.latestVersionRecordId(recordA), recordB);
    }


    function testMultiStepCorrectionPreservesEntireHistory() public {
        _submit(recordA);

        registry.submitEvidence(
            recordB,
            keccak256("correction-B"),
            "ipfs://correction-B",
            2,
            recordA
        );

        bytes32 recordC = keccak256("record-C");

        registry.submitEvidence(
            recordC,
            keccak256("correction-C"),
            "ipfs://correction-C",
            3,
            recordB
        );

        PIFDAFRegistryBase.EvidenceRecord memory version1 =
            registry.getEvidenceRecord(recordA);

        PIFDAFRegistryBase.EvidenceRecord memory version2 =
            registry.getEvidenceRecord(recordB);

        PIFDAFRegistryBase.EvidenceRecord memory version3 =
            registry.getEvidenceRecord(recordC);

        assertEq(version1.version, 1);
        assertEq(version2.version, 2);
        assertEq(version3.version, 3);

        assertEq(version2.supersedes, recordA);
        assertEq(version3.supersedes, recordB);

        assertTrue(registry.recordExists(recordA));
        assertTrue(registry.recordExists(recordB));
        assertTrue(registry.recordExists(recordC));

        assertEq(registry.latestVersionRecordId(recordA), recordC);
    }


    function testChallengeResolutionPreservesChallengeHistory() public {
        _submit(recordA);

        bytes32 reasonHash = keccak256("reason");
        bytes32 resolutionRef = keccak256("resolution");

        vm.prank(outsider);
        registry.challengeEvidence(recordA, reasonHash);

        bytes32 challengeId = registry.activeChallengeId(recordA);

        registry.resolveChallenge(
            recordA,
            PIFDAFRegistryBase.ChallengeResolution.Upheld,
            resolutionRef
        );

        PIFDAFRegistryBase.ChallengeRecord memory challenge =
            registry.getChallengeRecord(challengeId);

        assertEq(challenge.recordId, recordA);
        assertEq(challenge.challenger, outsider);
        assertEq(challenge.reasonHash, reasonHash);
        assertEq(
            uint256(challenge.resolution),
            uint256(PIFDAFRegistryBase.ChallengeResolution.Upheld)
        );
        assertEq(challenge.resolutionReference, resolutionRef);
        assertEq(challenge.resolvedBy, address(this));
        assertEq(registry.challengeCount(recordA), 1);
    }

    function testRejectedChallengeRestoresPreviousStatus() public {
        _submit(recordA);

        registry.markIntegrityChecked(recordA);

        vm.prank(reviewer);
        registry.beginReview(recordA);

        vm.prank(outsider);
        registry.challengeEvidence(recordA, keccak256("reason"));

        registry.resolveChallenge(
            recordA,
            PIFDAFRegistryBase.ChallengeResolution.Rejected,
            keccak256("rejection-reference")
        );

        PIFDAFRegistryBase.EvidenceRecord memory record =
            registry.getEvidenceRecord(recordA);

        assertEq(
            uint256(record.status),
            uint256(PIFDAFRegistryBase.EvidenceStatus.UnderReview)
        );
    }

    function testUnresolvedChallengeCannotBeReferred() public {
        _submit(recordA);

        vm.prank(outsider);
        registry.challengeEvidence(recordA);

        vm.expectRevert(
            PIFDAFRegistryBase.InvalidStatusTransition.selector
        );

        vm.prank(referrer);
        registry.referEvidence(recordA, keccak256("referral"));
    }

    function testUnauthorizedCannotResolveChallenge() public {
        _submit(recordA);

        vm.prank(outsider);
        registry.challengeEvidence(recordA);

        vm.prank(outsider);
        vm.expectRevert(PIFDAFRegistryBase.Unauthorized.selector);

        registry.resolveChallenge(
            recordA,
            PIFDAFRegistryBase.ChallengeResolution.Upheld,
            keccak256("resolution")
        );
    }

    function testRejectedChallengeCanBeChallengedAgain() public {
        _submit(recordA);

        vm.prank(outsider);
        registry.challengeEvidence(recordA);

        registry.resolveChallenge(
            recordA,
            PIFDAFRegistryBase.ChallengeResolution.Rejected,
            keccak256("first-resolution")
        );

        vm.prank(address(0xCAFE));
        registry.challengeEvidence(recordA);

        assertEq(registry.challengeCount(recordA), 2);

        bytes32 secondChallengeId = registry.activeChallengeId(recordA);
        PIFDAFRegistryBase.ChallengeRecord memory challenge =
            registry.getChallengeRecord(secondChallengeId);

        assertEq(challenge.challenger, address(0xCAFE));
        assertEq(
            uint256(challenge.resolution),
            uint256(PIFDAFRegistryBase.ChallengeResolution.Pending)
        );
    }


    function testChallengeHistoryCanBeEnumerated() public {
        _submit(recordA);

        vm.prank(outsider);
        registry.challengeEvidence(recordA, keccak256("first-reason"));

        bytes32 firstChallengeId = registry.activeChallengeId(recordA);

        registry.resolveChallenge(
            recordA,
            PIFDAFRegistryBase.ChallengeResolution.Rejected,
            keccak256("first-resolution")
        );

        vm.prank(outsider);
        registry.challengeEvidence(recordA, keccak256("second-reason"));

        bytes32 secondChallengeId = registry.activeChallengeId(recordA);

        assertEq(registry.challengeCount(recordA), 2);
        assertTrue(firstChallengeId != secondChallengeId);

        assertEq(registry.challengeIdAt(recordA, 0), firstChallengeId);
        assertEq(registry.challengeIdAt(recordA, 1), secondChallengeId);

        assertEq(
            registry.getChallengeIdByIndex(recordA, 0),
            firstChallengeId
        );

        assertEq(
            registry.getChallengeIdByIndex(recordA, 1),
            secondChallengeId
        );

        // The first challenge remains retrievable after a second challenge.
        PIFDAFRegistryBase.ChallengeRecord memory firstChallenge =
            registry.getChallengeRecord(firstChallengeId);

        assertEq(firstChallenge.reasonHash, keccak256("first-reason"));
    }

    function testChallengeHistoryRejectsOutOfBoundsIndex() public {
        _submit(recordA);

        vm.expectRevert(
            PIFDAFRegistryBase.ChallengeIndexOutOfBounds.selector
        );

        registry.getChallengeIdByIndex(recordA, 0);
    }


    function testOnlyAssignedReviewerCanBeginReview() public {
        _submit(recordA);
        registry.markIntegrityChecked(recordA);

        vm.prank(outsider);
        vm.expectRevert(PIFDAFRegistryBase.RoleNotAssigned.selector);
        registry.beginReview(recordA);
    }

    function testOnlyAssignedAttestorCanAttest() public {
        _submit(recordA);
        registry.markIntegrityChecked(recordA);

        vm.prank(reviewer);
        registry.beginReview(recordA);

        vm.prank(outsider);
        vm.expectRevert(PIFDAFRegistryBase.RoleNotAssigned.selector);
        registry.attestEvidence(recordA);
    }

    function testSubmitterCannotAttestOwnEvidence() public {
        _submit(recordA);
        registry.markIntegrityChecked(recordA);

        vm.prank(reviewer);
        registry.beginReview(recordA);

        registry.setAttestor(operator, true);

        vm.expectRevert(
            PIFDAFRegistryBase.SubmitterCannotAttest.selector
        );
        registry.attestEvidence(recordA);
    }

    function testReviewerCannotAttestSameEvidence() public {
        _submit(recordA);
        registry.markIntegrityChecked(recordA);

        vm.prank(reviewer);
        registry.beginReview(recordA);

        registry.setAttestor(reviewer, true);

        vm.prank(reviewer);
        vm.expectRevert(
            PIFDAFRegistryBase.ReviewerCannotAttest.selector
        );
        registry.attestEvidence(recordA);
    }

    function testReviewerAndAttestorAreRecordedSeparately() public {
        _submit(recordA);
        registry.markIntegrityChecked(recordA);

        vm.prank(reviewer);
        registry.beginReview(recordA);

        vm.prank(attestor);
        registry.attestEvidence(recordA);

        assertEq(registry.reviewerOfRecord(recordA), reviewer);
        assertEq(registry.attestorOfRecord(recordA), attestor);
        assertTrue(reviewer != attestor);
    }

    function testOnlyAssignedReferrerCanReferEvidence() public {
        _submit(recordA);
        registry.markIntegrityChecked(recordA);

        vm.prank(reviewer);
        registry.beginReview(recordA);

        vm.prank(attestor);
        registry.attestEvidence(recordA);

        vm.prank(outsider);
        vm.expectRevert(PIFDAFRegistryBase.RoleNotAssigned.selector);
        registry.referEvidence(recordA, keccak256("referral"));
    }

    function testNonOperatorCannotAssignRoles() public {
        vm.prank(outsider);
        vm.expectRevert(PIFDAFRegistryBase.Unauthorized.selector);
        registry.setReviewer(outsider, true);
    }

    function testOperatorCanRevokeReviewerRole() public {
        assertTrue(registry.isReviewer(reviewer));

        registry.setReviewer(reviewer, false);

        assertFalse(registry.isReviewer(reviewer));

        _submit(recordA);
        registry.markIntegrityChecked(recordA);

        vm.prank(reviewer);
        vm.expectRevert(PIFDAFRegistryBase.RoleNotAssigned.selector);
        registry.beginReview(recordA);
    }

}
