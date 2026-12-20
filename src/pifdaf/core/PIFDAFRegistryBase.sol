// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {
    IPIFDAFOperatorPrivileges
} from "../interfaces/IPIFDAFOperatorPrivileges.sol";

/// @title PIFDAFRegistryBase
/// @notice Shared evidence lifecycle and challenge-resolution history.
/// @dev Evidence bytes remain off-chain. This contract stores hashes,
/// references, lifecycle states, and auditable challenge records.
abstract contract PIFDAFRegistryBase {
    enum EvidenceStatus {
        Submitted,
        IntegrityChecked,
        UnderReview,
        Attested,
        Challenged,
        Referred,
        OutcomeRecorded,
        ChallengeResolved
    }

    enum ChallengeResolution {
        Pending,
        Upheld,
        Rejected,
        Inconclusive
    }

    struct EvidenceRecord {
        bytes32 recordId;
        bytes32 sourceHash;
        string sourceURI;
        address submittedBy;
        uint64 submittedAt;
        uint32 version;
        EvidenceStatus status;
        bytes32 supersedes;
    }

    struct ChallengeRecord {
        bytes32 challengeId;
        bytes32 recordId;
        address challenger;
        bytes32 reasonHash;
        uint64 challengedAt;
        EvidenceStatus previousStatus;
        ChallengeResolution resolution;
        bytes32 resolutionReference;
        address resolvedBy;
        uint64 resolvedAt;
    }

    IPIFDAFOperatorPrivileges public immutable privileges;

    mapping(bytes32 => EvidenceRecord) internal evidenceRecords;
    mapping(bytes32 => bool) public recordExists;

    mapping(bytes32 => bytes32) public rootRecordId;
    mapping(bytes32 => bytes32) public latestVersionRecordId;

    mapping(bytes32 => ChallengeRecord) internal challengeRecords;
    mapping(bytes32 => bytes32) public activeChallengeId;
    mapping(bytes32 => uint256) public challengeCount;
    // Zero-based index of every challenge created for an evidence record.
    mapping(bytes32 => mapping(uint256 => bytes32)) public challengeIdAt;

    mapping(address => bool) public isReviewer;
    mapping(address => bool) public isAttestor;
    mapping(address => bool) public isReferrer;

    mapping(bytes32 => address) public reviewerOfRecord;
    mapping(bytes32 => address) public attestorOfRecord;


    uint256 public totalEvidenceRecords;

    error Unauthorized();
    error InvalidAddress();
    error InvalidRecordId();
    error InvalidSourceHash();
    error RecordAlreadyExists();
    error RecordNotFound();
    error InvalidStatusTransition();
    error InvalidVersion();
    error InvalidSupersededRecord();
    error SupersededRecordNotLatest();
    error ChallengeNotFound();
    error ChallengeIndexOutOfBounds();
    error ChallengeAlreadyResolved();
    error InvalidChallengeResolution();
    error InvalidRoleAccount();
    error RoleNotAssigned();
    error SubmitterCannotAttest();
    error ReviewerCannotAttest();

    event ReviewerRoleUpdated(address indexed account, bool enabled);
    event AttestorRoleUpdated(address indexed account, bool enabled);
    event ReferrerRoleUpdated(address indexed account, bool enabled);

    event EvidenceSubmitted(
        bytes32 indexed recordId,
        bytes32 indexed sourceHash,
        address indexed submittedBy,
        uint32 version,
        bytes32 supersedes
    );

    event EvidenceStatusChanged(
        bytes32 indexed recordId,
        EvidenceStatus previousStatus,
        EvidenceStatus newStatus,
        address indexed changedBy
    );

    event EvidenceChallenged(
        bytes32 indexed challengeId,
        bytes32 indexed recordId,
        address indexed challenger,
        bytes32 reasonHash
    );

    event ChallengeResolved(
        bytes32 indexed challengeId,
        bytes32 indexed recordId,
        ChallengeResolution resolution,
        bytes32 resolutionReference,
        address resolvedBy
    );

    event EvidenceReferred(
        bytes32 indexed recordId,
        bytes32 indexed referralReference,
        address indexed referredBy
    );

    event EvidenceOutcomeRecorded(
        bytes32 indexed recordId,
        bytes32 indexed outcomeReference,
        address indexed recordedBy
    );

    modifier onlyOperator() {
        if (!privileges.isOperator(msg.sender)) revert Unauthorized();
        _;
    }

    modifier onlyReviewer() {
        if (!isReviewer[msg.sender]) revert RoleNotAssigned();
        _;
    }

    modifier onlyAttestor() {
        if (!isAttestor[msg.sender]) revert RoleNotAssigned();
        _;
    }

    modifier onlyReferrer() {
        if (!isReferrer[msg.sender]) revert RoleNotAssigned();
        _;
    }

    constructor(address operatorPrivileges) {
        if (operatorPrivileges == address(0)) revert InvalidAddress();
        privileges = IPIFDAFOperatorPrivileges(operatorPrivileges);
    }

    /// @notice Operator-controlled assignment of independent workflow roles.
    function setReviewer(address account, bool enabled) external onlyOperator {
        if (account == address(0)) revert InvalidRoleAccount();
        isReviewer[account] = enabled;
        emit ReviewerRoleUpdated(account, enabled);
    }

    function setAttestor(address account, bool enabled) external onlyOperator {
        if (account == address(0)) revert InvalidRoleAccount();
        isAttestor[account] = enabled;
        emit AttestorRoleUpdated(account, enabled);
    }

    function setReferrer(address account, bool enabled) external onlyOperator {
        if (account == address(0)) revert InvalidRoleAccount();
        isReferrer[account] = enabled;
        emit ReferrerRoleUpdated(account, enabled);
    }

    function submitEvidence(
        bytes32 recordId,
        bytes32 sourceHash,
        string calldata sourceURI,
        uint32 version,
        bytes32 supersedes
    ) external returns (bytes32) {
        if (recordId == bytes32(0)) revert InvalidRecordId();
        if (sourceHash == bytes32(0)) revert InvalidSourceHash();
        if (recordExists[recordId]) revert RecordAlreadyExists();
        if (version == 0) revert InvalidVersion();

        bytes32 rootId;

        if (supersedes == bytes32(0)) {
            if (version != 1) revert InvalidVersion();
            rootId = recordId;
        } else {
            if (!recordExists[supersedes]) {
                revert InvalidSupersededRecord();
            }

            rootId = rootRecordId[supersedes];

            if (latestVersionRecordId[rootId] != supersedes) {
                revert SupersededRecordNotLatest();
            }

            if (version != evidenceRecords[supersedes].version + 1) {
                revert InvalidVersion();
            }
        }

        evidenceRecords[recordId] = EvidenceRecord({
            recordId: recordId,
            sourceHash: sourceHash,
            sourceURI: sourceURI,
            submittedBy: msg.sender,
            submittedAt: uint64(block.timestamp),
            version: version,
            status: EvidenceStatus.Submitted,
            supersedes: supersedes
        });

        recordExists[recordId] = true;
        rootRecordId[recordId] = rootId;
        latestVersionRecordId[rootId] = recordId;
        totalEvidenceRecords++;

        emit EvidenceSubmitted(
            recordId,
            sourceHash,
            msg.sender,
            version,
            supersedes
        );

        return recordId;
    }

    function markIntegrityChecked(bytes32 recordId) external onlyOperator {
        _requireStatus(recordId, EvidenceStatus.Submitted);
        _changeStatus(recordId, EvidenceStatus.IntegrityChecked);
    }

    function beginReview(bytes32 recordId) external onlyReviewer {
        _requireStatus(recordId, EvidenceStatus.IntegrityChecked);
        reviewerOfRecord[recordId] = msg.sender;
        _changeStatus(recordId, EvidenceStatus.UnderReview);
    }

    function attestEvidence(bytes32 recordId) external onlyAttestor {
        _requireStatus(recordId, EvidenceStatus.UnderReview);

        EvidenceRecord storage record = evidenceRecords[recordId];

        if (msg.sender == record.submittedBy) {
            revert SubmitterCannotAttest();
        }

        if (msg.sender == reviewerOfRecord[recordId]) {
            revert ReviewerCannotAttest();
        }

        attestorOfRecord[recordId] = msg.sender;
        _changeStatus(recordId, EvidenceStatus.Attested);
    }

    /// @notice Backward-compatible challenge entry point without a reason hash.
    function challengeEvidence(bytes32 recordId) external {
        _createChallenge(recordId, bytes32(0));
    }

    /// @notice Creates a challenge with an optional off-chain reason hash.
    function challengeEvidence(
        bytes32 recordId,
        bytes32 reasonHash
    ) external {
        _createChallenge(recordId, reasonHash);
    }

    function _createChallenge(
        bytes32 recordId,
        bytes32 reasonHash
    ) internal {
        if (!recordExists[recordId]) revert RecordNotFound();

        EvidenceStatus current = evidenceRecords[recordId].status;

        if (
            current != EvidenceStatus.Submitted &&
            current != EvidenceStatus.IntegrityChecked &&
            current != EvidenceStatus.UnderReview &&
            current != EvidenceStatus.Attested
        ) {
            revert InvalidStatusTransition();
        }

        uint256 nextCount = challengeCount[recordId] + 1;

        bytes32 challengeId = keccak256(
            abi.encode(recordId, nextCount)
        );

        challengeCount[recordId] = nextCount;
        challengeIdAt[recordId][nextCount - 1] = challengeId;
        activeChallengeId[recordId] = challengeId;

        challengeRecords[challengeId] = ChallengeRecord({
            challengeId: challengeId,
            recordId: recordId,
            challenger: msg.sender,
            reasonHash: reasonHash,
            challengedAt: uint64(block.timestamp),
            previousStatus: current,
            resolution: ChallengeResolution.Pending,
            resolutionReference: bytes32(0),
            resolvedBy: address(0),
            resolvedAt: 0
        });

        emit EvidenceChallenged(
            challengeId,
            recordId,
            msg.sender,
            reasonHash
        );

        _changeStatus(recordId, EvidenceStatus.Challenged);
    }

    /// @notice Records an operator's internal resolution of a challenge.
    /// @dev This is not a court ruling or government certification.
    function resolveChallenge(
        bytes32 recordId,
        ChallengeResolution resolution,
        bytes32 resolutionReference
    ) external onlyOperator {
        if (!recordExists[recordId]) revert RecordNotFound();

        if (evidenceRecords[recordId].status != EvidenceStatus.Challenged) {
            revert InvalidStatusTransition();
        }

        if (
            resolution == ChallengeResolution.Pending ||
            resolutionReference == bytes32(0)
        ) {
            revert InvalidChallengeResolution();
        }

        bytes32 challengeId = activeChallengeId[recordId];
        if (challengeId == bytes32(0)) revert ChallengeNotFound();

        ChallengeRecord storage challenge = challengeRecords[challengeId];

        if (challenge.resolution != ChallengeResolution.Pending) {
            revert ChallengeAlreadyResolved();
        }

        challenge.resolution = resolution;
        challenge.resolutionReference = resolutionReference;
        challenge.resolvedBy = msg.sender;
        challenge.resolvedAt = uint64(block.timestamp);

        if (resolution == ChallengeResolution.Rejected) {
            _changeStatus(recordId, challenge.previousStatus);
        } else {
            _changeStatus(recordId, EvidenceStatus.ChallengeResolved);
        }

        emit ChallengeResolved(
            challengeId,
            recordId,
            resolution,
            resolutionReference,
            msg.sender
        );
    }

    function getChallengeRecord(
        bytes32 challengeId
    ) external view returns (ChallengeRecord memory) {
        ChallengeRecord memory challenge = challengeRecords[challengeId];

        if (challenge.challengeId == bytes32(0)) {
            revert ChallengeNotFound();
        }

        return challenge;
    }

    /// @notice Returns a challenge ID using its zero-based history index.
    /// @dev Index 0 is the first challenge for the evidence record.
    function getChallengeIdByIndex(
        bytes32 recordId,
        uint256 index
    ) external view returns (bytes32) {
        if (!recordExists[recordId]) revert RecordNotFound();
        if (index >= challengeCount[recordId]) {
            revert ChallengeIndexOutOfBounds();
        }

        return challengeIdAt[recordId][index];
    }

    function referEvidence(
        bytes32 recordId,
        bytes32 referralReference
    ) external onlyReferrer {
        if (!recordExists[recordId]) revert RecordNotFound();
        if (referralReference == bytes32(0)) revert InvalidRecordId();

        EvidenceStatus current = evidenceRecords[recordId].status;

        if (
            current != EvidenceStatus.Attested &&
            current != EvidenceStatus.ChallengeResolved
        ) {
            revert InvalidStatusTransition();
        }

        if (current == EvidenceStatus.ChallengeResolved) {
            bytes32 challengeId = activeChallengeId[recordId];

            ChallengeResolution resolution =
                challengeRecords[challengeId].resolution;

            if (
                resolution != ChallengeResolution.Upheld &&
                resolution != ChallengeResolution.Inconclusive
            ) {
                revert InvalidStatusTransition();
            }
        }

        _changeStatus(recordId, EvidenceStatus.Referred);

        emit EvidenceReferred(
            recordId,
            referralReference,
            msg.sender
        );
    }

    function recordOutcome(
        bytes32 recordId,
        bytes32 outcomeReference
    ) external onlyOperator {
        if (!recordExists[recordId]) revert RecordNotFound();
        if (outcomeReference == bytes32(0)) revert InvalidRecordId();

        _requireStatus(recordId, EvidenceStatus.Referred);
        _changeStatus(recordId, EvidenceStatus.OutcomeRecorded);

        emit EvidenceOutcomeRecorded(
            recordId,
            outcomeReference,
            msg.sender
        );
    }

    function getEvidenceRecord(
        bytes32 recordId
    ) external view returns (EvidenceRecord memory) {
        if (!recordExists[recordId]) revert RecordNotFound();
        return evidenceRecords[recordId];
    }

    function _requireStatus(
        bytes32 recordId,
        EvidenceStatus expected
    ) internal view {
        if (!recordExists[recordId]) revert RecordNotFound();

        if (evidenceRecords[recordId].status != expected) {
            revert InvalidStatusTransition();
        }
    }

    function _changeStatus(
        bytes32 recordId,
        EvidenceStatus newStatus
    ) internal {
        EvidenceRecord storage record = evidenceRecords[recordId];
        EvidenceStatus previousStatus = record.status;

        record.status = newStatus;

        emit EvidenceStatusChanged(
            recordId,
            previousStatus,
            newStatus,
            msg.sender
        );
    }
}
