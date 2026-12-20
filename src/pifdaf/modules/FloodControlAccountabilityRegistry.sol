// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "../core/PIFDAFRegistryBase.sol";

interface IProcurementProjectReader {
    function projects(bytes32 projectId)
        external
        view
        returns (
            bytes32 contractorId,
            string memory agency,
            string memory description,
            string memory location,
            uint256 budget,
            uint256 disbursed,
            uint64 startDate,
            uint64 completionDate,
            uint8 status,
            bool hasMilestoneEvidence
        );
}

/// @title FloodControlAccountabilityRegistry
/// @notice Associates PIFDAF evidence with existing procurement projects.
/// @dev Historical links are preserved. Current status is derived separately.
contract FloodControlAccountabilityRegistry is PIFDAFRegistryBase {
    enum EvidenceCategory {
        Contract,
        Payment,
        Inspection,
        PhysicalAccomplishment,
        Completion,
        Audit,
        Other
    }

    IProcurementProjectReader public immutable procurementRegistry;

    mapping(bytes32 => bytes32) public evidenceProjectId;
    mapping(bytes32 => EvidenceCategory) public evidenceCategory;
    mapping(bytes32 => bool) public projectEvidenceLinked;

    error ProjectNotFound();
    error EvidenceAlreadyLinked();
    error ParentEvidenceNotLinked();
    error CorrectionLinkMismatch();
    error NotEvidenceSubmitter();
    error SupersededEvidenceCannotBeLinked();
    error ChallengedEvidenceCannotBeLinked();

    event ProjectEvidenceLinked(
        bytes32 indexed projectId,
        bytes32 indexed recordId,
        EvidenceCategory category,
        address indexed linkedBy
    );

    constructor(
        address operatorPrivileges,
        address procurementRegistryAddress
    ) PIFDAFRegistryBase(operatorPrivileges) {
        if (procurementRegistryAddress == address(0)) {
            revert InvalidAddress();
        }

        procurementRegistry =
            IProcurementProjectReader(procurementRegistryAddress);
    }

    function linkEvidenceToProject(
        bytes32 recordId,
        bytes32 projectId,
        EvidenceCategory category
    ) external {
        if (!recordExists[recordId]) revert RecordNotFound();

        if (projectEvidenceLinked[recordId]) {
            revert EvidenceAlreadyLinked();
        }

        EvidenceRecord storage record = evidenceRecords[recordId];

        if (
            msg.sender != record.submittedBy &&
            !privileges.isOperator(msg.sender)
        ) {
            revert NotEvidenceSubmitter();
        }

        bytes32 rootId = rootRecordId[recordId];

        if (latestVersionRecordId[rootId] != recordId) {
            revert SupersededEvidenceCannotBeLinked();
        }

        if (
            record.status == EvidenceStatus.Challenged ||
            record.status == EvidenceStatus.ChallengeResolved
        ) {
            revert ChallengedEvidenceCannotBeLinked();
        }

        if (record.supersedes == bytes32(0)) {
            _requireExistingProject(projectId);
        } else {
            bytes32 parentId = record.supersedes;

            if (!projectEvidenceLinked[parentId]) {
                revert ParentEvidenceNotLinked();
            }

            if (
                evidenceProjectId[parentId] != projectId ||
                evidenceCategory[parentId] != category
            ) {
                revert CorrectionLinkMismatch();
            }
        }

        evidenceProjectId[recordId] = projectId;
        evidenceCategory[recordId] = category;
        projectEvidenceLinked[recordId] = true;

        emit ProjectEvidenceLinked(
            projectId,
            recordId,
            category,
            msg.sender
        );
    }

    /// @notice Returns whether a linked record is the current usable version.
    /// @dev This does not certify the truth or authenticity of the evidence.
    function isCurrentProjectEvidence(
        bytes32 recordId
    ) external view returns (bool) {
        if (!projectEvidenceLinked[recordId]) return false;

        EvidenceRecord storage record = evidenceRecords[recordId];

        if (
            record.status == EvidenceStatus.Challenged ||
            record.status == EvidenceStatus.ChallengeResolved
        ) {
            return false;
        }

        return latestVersionRecordId[rootRecordId[recordId]] == recordId;
    }

    function _requireExistingProject(bytes32 projectId) internal view {
        (bool success, bytes memory result) = address(procurementRegistry)
            .staticcall(
                abi.encodeWithSelector(
                    IProcurementProjectReader.projects.selector,
                    projectId
                )
            );

        if (!success || result.length < 64) {
            revert ProjectNotFound();
        }

        (, string memory agency) = abi.decode(
            result,
            (bytes32, string)
        );

        if (bytes(agency).length == 0) {
            revert ProjectNotFound();
        }
    }
}
