// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./OperatorPrivilegesV2.sol";

contract BakerySupplySettlementRegistry {
    enum BatchStatus {
        None,
        Open,
        Disputed,
        Settled,
        Resolved
    }

    struct SupplyBatch {
        bytes32 batchId;
        bytes32 termsHash;
        uint256 grossAmount;
        uint256 deductionAmount;
        bytes32 deductionReasonHash;
        uint64 createdAt;
        uint64 settledAt;
        BatchStatus status;
        address recordedBy;
    }

    OperatorPrivilegesV2 public immutable privileges;

    mapping(bytes32 => SupplyBatch) private _batches;

    error Unauthorized();
    error InvalidBatchId();
    error ZeroHash();
    error ZeroAmount();
    error BatchAlreadyExists();
    error BatchNotFound();
    error InvalidDeduction();
    error InvalidStatusTransition(BatchStatus current, BatchStatus next);

    event BatchRecorded(bytes32 indexed batchId, bytes32 termsHash, uint256 grossAmount, address indexed recordedBy);
    event BatchDisputed(bytes32 indexed batchId, uint256 proposedDeduction, bytes32 reasonHash);
    event BatchSettled(
        bytes32 indexed batchId, uint256 grossAmount, uint256 deductionAmount, uint256 netPayout, bytes32 reasonHash
    );
    event BatchResolved(bytes32 indexed batchId, uint256 finalDeduction, uint256 netPayout, bytes32 resolutionHash);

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

    function recordBatch(bytes32 batchId, bytes32 termsHash, uint256 grossAmount) external onlyOperator {
        if (batchId == bytes32(0)) revert InvalidBatchId();
        if (termsHash == bytes32(0)) revert ZeroHash();
        if (grossAmount == 0) revert ZeroAmount();
        if (_batches[batchId].status != BatchStatus.None) revert BatchAlreadyExists();

        _batches[batchId] = SupplyBatch({
            batchId: batchId,
            termsHash: termsHash,
            grossAmount: grossAmount,
            deductionAmount: 0,
            deductionReasonHash: bytes32(0),
            createdAt: uint64(block.timestamp),
            settledAt: 0,
            status: BatchStatus.Open,
            recordedBy: msg.sender
        });

        emit BatchRecorded(batchId, termsHash, grossAmount, msg.sender);
    }

    function flagDispute(bytes32 batchId, uint256 proposedDeduction, bytes32 reasonHash) external onlyOperator {
        SupplyBatch storage b = _batches[batchId];
        if (b.status == BatchStatus.None) revert BatchNotFound();
        if (b.status != BatchStatus.Open) {
            revert InvalidStatusTransition(b.status, BatchStatus.Disputed);
        }
        if (proposedDeduction > b.grossAmount) revert InvalidDeduction();
        if (reasonHash == bytes32(0)) revert ZeroHash();

        b.deductionAmount = proposedDeduction;
        b.deductionReasonHash = reasonHash;
        b.status = BatchStatus.Disputed;

        emit BatchDisputed(batchId, proposedDeduction, reasonHash);
    }

    function settleBatch(bytes32 batchId, uint256 deductionAmount, bytes32 reasonHash) external onlyOperator {
        SupplyBatch storage b = _batches[batchId];
        if (b.status == BatchStatus.None) revert BatchNotFound();
        if (b.status != BatchStatus.Open) {
            revert InvalidStatusTransition(b.status, BatchStatus.Settled);
        }
        if (deductionAmount > b.grossAmount) revert InvalidDeduction();
        if (deductionAmount > 0 && reasonHash == bytes32(0)) revert ZeroHash();

        b.deductionAmount = deductionAmount;
        b.deductionReasonHash = reasonHash;
        b.settledAt = uint64(block.timestamp);
        b.status = BatchStatus.Settled;

        uint256 netPayout = b.grossAmount - deductionAmount;
        emit BatchSettled(batchId, b.grossAmount, deductionAmount, netPayout, reasonHash);
    }

    function resolveDispute(bytes32 batchId, uint256 finalDeduction, bytes32 resolutionHash) external onlyOperator {
        SupplyBatch storage b = _batches[batchId];
        if (b.status == BatchStatus.None) revert BatchNotFound();
        if (b.status != BatchStatus.Disputed) {
            revert InvalidStatusTransition(b.status, BatchStatus.Resolved);
        }
        if (finalDeduction > b.grossAmount) revert InvalidDeduction();
        if (resolutionHash == bytes32(0)) revert ZeroHash();

        b.deductionAmount = finalDeduction;
        b.deductionReasonHash = resolutionHash;
        b.settledAt = uint64(block.timestamp);
        b.status = BatchStatus.Resolved;

        uint256 netPayout = b.grossAmount - finalDeduction;
        emit BatchResolved(batchId, finalDeduction, netPayout, resolutionHash);
    }

    function getBatch(bytes32 batchId) external view returns (SupplyBatch memory) {
        if (_batches[batchId].status == BatchStatus.None) revert BatchNotFound();
        return _batches[batchId];
    }
}
