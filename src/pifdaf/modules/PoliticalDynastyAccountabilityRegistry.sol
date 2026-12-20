// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "../core/PIFDAFRegistryBase.sol";

/// @title PoliticalDynastyAccountabilityRegistry
/// @notice Records public-office, relationship, and political-concentration
///         information with links to PIFDAF evidence.
/// @dev This registry does not determine legal violations or candidate eligibility.
///      Personal documents and sensitive source data remain off-chain.
contract PoliticalDynastyAccountabilityRegistry is PIFDAFRegistryBase {
    enum RelationshipType {
        Parent,
        Child,
        Sibling,
        Spouse,
        Other
    }

    enum RelationshipAssessment {
        Pending,
        EvidenceSupported,
        EvidenceNotSupported,
        Inconclusive
    }

    struct OfficialRecord {
        bytes32 officialId;
        bytes32 identityReferenceHash;
        bytes32 evidenceRecordId;
        address registeredBy;
        uint64 registeredAt;
    }

    struct PositionRecord {
        bytes32 positionId;
        bytes32 officialId;
        bytes32 officeReferenceHash;
        bytes32 jurisdictionReferenceHash;
        bytes32 evidenceRecordId;
        uint64 startDate;
        uint64 endDate;
        address recordedBy;
        uint64 recordedAt;
    }

    struct RelationshipClaim {
        bytes32 claimId;
        bytes32 officialA;
        bytes32 officialB;
        RelationshipType relationshipType;
        bytes32 evidenceRecordId;
        RelationshipAssessment assessment;
        address submittedBy;
        uint64 submittedAt;
    }

    struct AssessmentRevision {
        uint256 revision;
        RelationshipAssessment previousAssessment;
        RelationshipAssessment newAssessment;
        address assessedBy;
        uint64 assessedAt;
    }

    struct ConcentrationIndicator {
        bytes32 indicatorId;
        bytes32 jurisdictionReferenceHash;
        uint64 periodStart;
        uint64 periodEnd;
        uint32 concentrationBps;
        bytes32 methodologyHash;
        bytes32 evidenceRecordId;
        address submittedBy;
        uint64 submittedAt;
    }

    mapping(bytes32 => OfficialRecord) public officials;
    mapping(bytes32 => bool) public officialExists;

    mapping(bytes32 => PositionRecord) public positions;
    mapping(bytes32 => bool) public positionExists;

    mapping(bytes32 => RelationshipClaim) public relationshipClaims;
    mapping(bytes32 => bool) public relationshipClaimExists;

    mapping(bytes32 => uint256) public assessmentRevisionCount;
    mapping(bytes32 => mapping(uint256 => AssessmentRevision))
        private assessmentRevisions;

    mapping(bytes32 => ConcentrationIndicator) public concentrationIndicators;
    mapping(bytes32 => bool) public concentrationIndicatorExists;

    uint256 public totalOfficials;
    uint256 public totalPositions;
    uint256 public totalRelationshipClaims;
    uint256 public totalConcentrationIndicators;

    error OfficialAlreadyExists();
    error OfficialNotFound();
    error PositionAlreadyExists();
    error PositionNotFound();
    error RelationshipClaimAlreadyExists();
    error RelationshipClaimNotFound();
    error ConcentrationIndicatorAlreadyExists();
    error InvalidReferenceHash();
    error InvalidRelationship();
    error InvalidDateRange();
    error InvalidConcentrationValue();
    error NotEvidenceSubmitter();
    error EvidenceNotCurrent();
    error EvidenceNotAttested();
    error InvalidAssessment();

    event OfficialRegistered(
        bytes32 indexed officialId,
        bytes32 indexed identityReferenceHash,
        bytes32 indexed evidenceRecordId,
        address registeredBy
    );

    event PositionRecorded(
        bytes32 indexed positionId,
        bytes32 indexed officialId,
        bytes32 indexed jurisdictionReferenceHash,
        bytes32 evidenceRecordId,
        address recordedBy
    );

    event RelationshipClaimSubmitted(
        bytes32 indexed claimId,
        bytes32 indexed officialA,
        bytes32 indexed officialB,
        RelationshipType relationshipType,
        bytes32 evidenceRecordId,
        address submittedBy
    );

    event RelationshipClaimAssessed(
        bytes32 indexed claimId,
        RelationshipAssessment assessment,
        address assessedBy
    );

    event RelationshipAssessmentRevisionRecorded(
        bytes32 indexed claimId,
        uint256 indexed revision,
        RelationshipAssessment previousAssessment,
        RelationshipAssessment newAssessment,
        address assessedBy,
        uint64 assessedAt
    );

    event ConcentrationIndicatorRecorded(
        bytes32 indexed indicatorId,
        bytes32 indexed jurisdictionReferenceHash,
        uint64 periodStart,
        uint64 periodEnd,
        uint32 concentrationBps,
        bytes32 evidenceRecordId,
        address submittedBy
    );

    constructor(address operatorPrivileges)
        PIFDAFRegistryBase(operatorPrivileges)
    {}

    /// @notice Registers a public-official reference.
    /// @dev identityReferenceHash should refer to a public/off-chain source,
    ///      not contain personal information itself.
    function registerOfficial(
        bytes32 officialId,
        bytes32 identityReferenceHash,
        bytes32 evidenceRecordId
    ) external {
        if (officialId == bytes32(0)) revert InvalidRecordId();
        if (identityReferenceHash == bytes32(0)) {
            revert InvalidReferenceHash();
        }
        if (officialExists[officialId]) revert OfficialAlreadyExists();

        _requireCurrentEvidence(evidenceRecordId);
        _requireEvidenceSubmitterOrOperator(evidenceRecordId);

        officials[officialId] = OfficialRecord({
            officialId: officialId,
            identityReferenceHash: identityReferenceHash,
            evidenceRecordId: evidenceRecordId,
            registeredBy: msg.sender,
            registeredAt: uint64(block.timestamp)
        });

        officialExists[officialId] = true;
        totalOfficials++;

        emit OfficialRegistered(
            officialId,
            identityReferenceHash,
            evidenceRecordId,
            msg.sender
        );
    }

    /// @notice Records a public position held by a registered official.
    /// @dev A zero endDate means no end date has been recorded.
    function recordPosition(
        bytes32 positionId,
        bytes32 officialId,
        bytes32 officeReferenceHash,
        bytes32 jurisdictionReferenceHash,
        uint64 startDate,
        uint64 endDate,
        bytes32 evidenceRecordId
    ) external {
        if (positionId == bytes32(0)) revert InvalidRecordId();
        if (positionExists[positionId]) revert PositionAlreadyExists();
        if (!officialExists[officialId]) revert OfficialNotFound();
        if (!_isCurrentOfficial(officialId)) revert EvidenceNotCurrent();

        if (
            officeReferenceHash == bytes32(0) ||
            jurisdictionReferenceHash == bytes32(0)
        ) {
            revert InvalidReferenceHash();
        }

        if (endDate != 0 && endDate < startDate) {
            revert InvalidDateRange();
        }

        _requireCurrentEvidence(evidenceRecordId);
        _requireEvidenceSubmitterOrOperator(evidenceRecordId);

        positions[positionId] = PositionRecord({
            positionId: positionId,
            officialId: officialId,
            officeReferenceHash: officeReferenceHash,
            jurisdictionReferenceHash: jurisdictionReferenceHash,
            evidenceRecordId: evidenceRecordId,
            startDate: startDate,
            endDate: endDate,
            recordedBy: msg.sender,
            recordedAt: uint64(block.timestamp)
        });

        positionExists[positionId] = true;
        totalPositions++;

        emit PositionRecorded(
            positionId,
            officialId,
            jurisdictionReferenceHash,
            evidenceRecordId,
            msg.sender
        );
    }

    /// @notice Submits a claimed family relationship between two officials.
    /// @dev A claim is not automatically verified by being registered.
    ///      Surname similarity alone is not evidence of a relationship.
    function submitRelationshipClaim(
        bytes32 claimId,
        bytes32 officialA,
        bytes32 officialB,
        RelationshipType relationshipType,
        bytes32 evidenceRecordId
    ) external {
        if (claimId == bytes32(0)) revert InvalidRecordId();

        if (relationshipClaimExists[claimId]) {
            revert RelationshipClaimAlreadyExists();
        }

        if (
            !officialExists[officialA] ||
            !officialExists[officialB]
        ) {
            revert OfficialNotFound();
        }

        if (officialA == officialB) revert InvalidRelationship();

        if (
            !_isCurrentOfficial(officialA) ||
            !_isCurrentOfficial(officialB)
        ) {
            revert EvidenceNotCurrent();
        }

        _requireCurrentEvidence(evidenceRecordId);
        _requireEvidenceSubmitterOrOperator(evidenceRecordId);

        relationshipClaims[claimId] = RelationshipClaim({
            claimId: claimId,
            officialA: officialA,
            officialB: officialB,
            relationshipType: relationshipType,
            evidenceRecordId: evidenceRecordId,
            assessment: RelationshipAssessment.Pending,
            submittedBy: msg.sender,
            submittedAt: uint64(block.timestamp)
        });

        relationshipClaimExists[claimId] = true;
        totalRelationshipClaims++;

        emit RelationshipClaimSubmitted(
            claimId,
            officialA,
            officialB,
            relationshipType,
            evidenceRecordId,
            msg.sender
        );
    }

    /// @notice Records an internal evidence assessment.
    /// @dev Only an operator can assess. Supporting evidence must have
    ///      completed the PIFDAF attestation stage.
    ///      This is not a court or government determination.
    function assessRelationshipClaim(
        bytes32 claimId,
        RelationshipAssessment assessment
    ) external onlyOperator {
        if (!relationshipClaimExists[claimId]) {
            revert RelationshipClaimNotFound();
        }

        if (assessment == RelationshipAssessment.Pending) {
            revert InvalidAssessment();
        }

        RelationshipClaim storage claim = relationshipClaims[claimId];

        _requireCurrentEvidence(claim.evidenceRecordId);

        EvidenceStatus status =
            evidenceRecords[claim.evidenceRecordId].status;

        if (
            status != EvidenceStatus.Attested &&
            status != EvidenceStatus.Referred &&
            status != EvidenceStatus.OutcomeRecorded
        ) {
            revert EvidenceNotAttested();
        }

        RelationshipAssessment previousAssessment = claim.assessment;
        uint256 revision = assessmentRevisionCount[claimId] + 1;
        uint64 assessedAt = uint64(block.timestamp);

        assessmentRevisions[claimId][revision] = AssessmentRevision({
            revision: revision,
            previousAssessment: previousAssessment,
            newAssessment: assessment,
            assessedBy: msg.sender,
            assessedAt: assessedAt
        });

        assessmentRevisionCount[claimId] = revision;
        claim.assessment = assessment;

        emit RelationshipClaimAssessed(
            claimId,
            assessment,
            msg.sender
        );

        emit RelationshipAssessmentRevisionRecorded(
            claimId,
            revision,
            previousAssessment,
            assessment,
            msg.sender,
            assessedAt
        );
    }

    /// @notice Returns one immutable assessment revision.
    function getAssessmentRevision(
        bytes32 claimId,
        uint256 revision
    ) external view returns (AssessmentRevision memory) {
        if (!relationshipClaimExists[claimId]) {
            revert RelationshipClaimNotFound();
        }

        if (
            revision == 0 ||
            revision > assessmentRevisionCount[claimId]
        ) {
            revert InvalidRecordId();
        }

        return assessmentRevisions[claimId][revision];
    }

    /// @notice Records a concentration metric with its methodology and evidence.
    /// @dev concentrationBps is a reported metric from 0 to 10,000.
    ///      It is not a finding of corruption or illegality.
    function recordConcentrationIndicator(
        bytes32 indicatorId,
        bytes32 jurisdictionReferenceHash,
        uint64 periodStart,
        uint64 periodEnd,
        uint32 concentrationBps,
        bytes32 methodologyHash,
        bytes32 evidenceRecordId
    ) external {
        if (indicatorId == bytes32(0)) revert InvalidRecordId();

        if (concentrationIndicatorExists[indicatorId]) {
            revert ConcentrationIndicatorAlreadyExists();
        }

        if (
            jurisdictionReferenceHash == bytes32(0) ||
            methodologyHash == bytes32(0)
        ) {
            revert InvalidReferenceHash();
        }

        if (periodEnd < periodStart) revert InvalidDateRange();
        if (concentrationBps > 10_000) {
            revert InvalidConcentrationValue();
        }

        _requireCurrentEvidence(evidenceRecordId);
        _requireEvidenceSubmitterOrOperator(evidenceRecordId);

        concentrationIndicators[indicatorId] = ConcentrationIndicator({
            indicatorId: indicatorId,
            jurisdictionReferenceHash: jurisdictionReferenceHash,
            periodStart: periodStart,
            periodEnd: periodEnd,
            concentrationBps: concentrationBps,
            methodologyHash: methodologyHash,
            evidenceRecordId: evidenceRecordId,
            submittedBy: msg.sender,
            submittedAt: uint64(block.timestamp)
        });

        concentrationIndicatorExists[indicatorId] = true;
        totalConcentrationIndicators++;

        emit ConcentrationIndicatorRecorded(
            indicatorId,
            jurisdictionReferenceHash,
            periodStart,
            periodEnd,
            concentrationBps,
            evidenceRecordId,
            msg.sender
        );
    }

    /// @notice Whether an official's linked evidence is still current and usable.
    function isCurrentOfficial(bytes32 officialId)
        external
        view
        returns (bool)
    {
        if (!officialExists[officialId]) return false;

        return _isCurrentOfficial(officialId);
    }

    function _isCurrentOfficial(bytes32 officialId)
        internal
        view
        returns (bool)
    {
        if (!officialExists[officialId]) return false;

        return _isCurrentEvidence(
            officials[officialId].evidenceRecordId
        );
    }

    function isCurrentPosition(bytes32 positionId)
        external
        view
        returns (bool)
    {
        if (!positionExists[positionId]) return false;

        PositionRecord storage position = positions[positionId];

        return
            _isCurrentEvidence(position.evidenceRecordId) &&
            _isCurrentOfficial(position.officialId);
    }

    function isCurrentRelationshipClaim(bytes32 claimId)
        external
        view
        returns (bool)
    {
        if (!relationshipClaimExists[claimId]) return false;

        RelationshipClaim storage claim = relationshipClaims[claimId];

        return
            _isCurrentEvidence(claim.evidenceRecordId) &&
            _isCurrentOfficial(claim.officialA) &&
            _isCurrentOfficial(claim.officialB);
    }

    function isCurrentConcentrationIndicator(bytes32 indicatorId)
        external
        view
        returns (bool)
    {
        if (!concentrationIndicatorExists[indicatorId]) return false;

        return _isCurrentEvidence(
            concentrationIndicators[indicatorId].evidenceRecordId
        );
    }

    function _requireEvidenceSubmitterOrOperator(
        bytes32 evidenceRecordId
    ) internal view {
        if (
            msg.sender != evidenceRecords[evidenceRecordId].submittedBy &&
            !privileges.isOperator(msg.sender)
        ) {
            revert NotEvidenceSubmitter();
        }
    }

    function _requireCurrentEvidence(bytes32 evidenceRecordId)
        internal
        view
    {
        if (!recordExists[evidenceRecordId]) revert RecordNotFound();

        if (!_isCurrentEvidence(evidenceRecordId)) {
            revert EvidenceNotCurrent();
        }
    }

    function _isCurrentEvidence(bytes32 evidenceRecordId)
        internal
        view
        returns (bool)
    {
        if (!recordExists[evidenceRecordId]) return false;

        EvidenceRecord storage record = evidenceRecords[evidenceRecordId];

        if (
            record.status == EvidenceStatus.Challenged ||
            record.status == EvidenceStatus.ChallengeResolved
        ) {
            return false;
        }

        return
            latestVersionRecordId[rootRecordId[evidenceRecordId]] ==
            evidenceRecordId;
    }
}
