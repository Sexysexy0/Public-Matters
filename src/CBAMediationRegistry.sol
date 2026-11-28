// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./OperatorPrivilegesV2.sol";

contract CBAMediationRegistry {
    enum CaseStatus {
        None,
        Open,
        Mediation,
        Escalated,
        Ratified,
        Closed
    }

    enum Party {
        None,
        Management,
        Union,
        Mediator
    }

    struct MediationCase {
        bytes32 caseId;
        bytes32 cbaTermsHash;
        uint64 createdAt;
        uint64 deadline;
        uint32 roundCount;
        CaseStatus status;
        address initiator;
    }

    struct ProposalEntry {
        uint32 round;
        Party submittedBy;
        bytes32 proposalHash;
        uint64 timestamp;
    }

    OperatorPrivilegesV2 public immutable privileges;

    mapping(bytes32 => MediationCase) private _cases;
    mapping(bytes32 => ProposalEntry[]) private _proposals;

    error Unauthorized();
    error InvalidCaseId();
    error CaseAlreadyExists();
    error CaseNotFound();
    error InvalidStatusTransition(CaseStatus current, CaseStatus next);
    error ZeroHash();
    error InvalidDeadline();

    event CaseOpened(bytes32 indexed caseId, bytes32 cbaTermsHash, uint64 deadline, address indexed initiator);
    event ProposalLogged(bytes32 indexed caseId, uint32 indexed round, Party indexed party, bytes32 proposalHash);
    event CaseStatusUpdated(bytes32 indexed caseId, CaseStatus previousStatus, CaseStatus newStatus, uint64 timestamp);

    modifier onlyOperator() {
        if (!privileges.isOperator(msg.sender)) {
            revert Unauthorized();
        }
        _;
    }

    constructor(address privilegesAddress) {
        if (privilegesAddress == address(0)) revert Unauthorized();
        privileges = OperatorPrivilegesV2(privilegesAddress);
    }

    function openCase(bytes32 caseId, bytes32 cbaTermsHash, uint64 deadline) external onlyOperator {
        if (caseId == bytes32(0)) revert InvalidCaseId();
        if (cbaTermsHash == bytes32(0)) revert ZeroHash();
        if (deadline <= block.timestamp) revert InvalidDeadline();
        if (_cases[caseId].status != CaseStatus.None) revert CaseAlreadyExists();

        _cases[caseId] = MediationCase({
            caseId: caseId,
            cbaTermsHash: cbaTermsHash,
            createdAt: uint64(block.timestamp),
            deadline: deadline,
            roundCount: 0,
            status: CaseStatus.Open,
            initiator: msg.sender
        });

        emit CaseOpened(caseId, cbaTermsHash, deadline, msg.sender);
    }

    function logProposal(bytes32 caseId, Party party, bytes32 proposalHash, uint64 nextDeadline) external onlyOperator {
        MediationCase storage c = _cases[caseId];
        if (c.status == CaseStatus.None) revert CaseNotFound();
        if (c.status == CaseStatus.Ratified || c.status == CaseStatus.Closed) {
            revert InvalidStatusTransition(c.status, CaseStatus.Mediation);
        }
        if (proposalHash == bytes32(0)) revert ZeroHash();
        if (nextDeadline <= block.timestamp) revert InvalidDeadline();

        uint32 nextRound = c.roundCount + 1;
        c.roundCount = nextRound;
        c.deadline = nextDeadline;

        CaseStatus prev = c.status;
        if (prev == CaseStatus.Open || prev == CaseStatus.Escalated) {
            c.status = CaseStatus.Mediation;
            emit CaseStatusUpdated(caseId, prev, CaseStatus.Mediation, uint64(block.timestamp));
        }

        _proposals[caseId].push(
            ProposalEntry({
                round: nextRound, submittedBy: party, proposalHash: proposalHash, timestamp: uint64(block.timestamp)
            })
        );

        emit ProposalLogged(caseId, nextRound, party, proposalHash);
    }

    function escalateExpiredCase(bytes32 caseId) external onlyOperator {
        MediationCase storage c = _cases[caseId];
        if (c.status == CaseStatus.None) revert CaseNotFound();
        if (c.status != CaseStatus.Open && c.status != CaseStatus.Mediation) {
            revert InvalidStatusTransition(c.status, CaseStatus.Escalated);
        }
        if (block.timestamp < c.deadline) revert InvalidDeadline();

        CaseStatus prev = c.status;
        c.status = CaseStatus.Escalated;
        emit CaseStatusUpdated(caseId, prev, CaseStatus.Escalated, uint64(block.timestamp));
    }

    function ratifyCase(bytes32 caseId, bytes32 finalTermsHash) external onlyOperator {
        MediationCase storage c = _cases[caseId];
        if (c.status == CaseStatus.None) revert CaseNotFound();
        if (c.status == CaseStatus.Ratified || c.status == CaseStatus.Closed) {
            revert InvalidStatusTransition(c.status, CaseStatus.Ratified);
        }
        if (finalTermsHash == bytes32(0)) revert ZeroHash();

        CaseStatus prev = c.status;
        c.cbaTermsHash = finalTermsHash;
        c.status = CaseStatus.Ratified;
        emit CaseStatusUpdated(caseId, prev, CaseStatus.Ratified, uint64(block.timestamp));
    }

    function closeCase(bytes32 caseId) external onlyOperator {
        MediationCase storage c = _cases[caseId];
        if (c.status == CaseStatus.None) revert CaseNotFound();
        if (c.status == CaseStatus.Closed) {
            revert InvalidStatusTransition(c.status, CaseStatus.Closed);
        }

        CaseStatus prev = c.status;
        c.status = CaseStatus.Closed;
        emit CaseStatusUpdated(caseId, prev, CaseStatus.Closed, uint64(block.timestamp));
    }

    function getCase(bytes32 caseId) external view returns (MediationCase memory) {
        if (_cases[caseId].status == CaseStatus.None) revert CaseNotFound();
        return _cases[caseId];
    }

    function getProposalCount(bytes32 caseId) external view returns (uint256) {
        return _proposals[caseId].length;
    }

    function getProposal(bytes32 caseId, uint256 index) external view returns (ProposalEntry memory) {
        return _proposals[caseId][index];
    }
}
