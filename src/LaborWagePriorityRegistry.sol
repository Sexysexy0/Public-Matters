// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title LaborWagePriorityRegistry
/// @notice Public tracker for labor wage and workers' rights commitments.
contract LaborWagePriorityRegistry {
    enum Status {
        Pending,
        InProgress,
        Completed,
        Stalled
    }

    struct Commitment {
        string title;
        string description;
        string responsibleAgency;
        uint256 targetDate;
        Status status;
        bytes32 evidenceHash;
        uint256 updatedAt;
    }

    address public owner;
    uint256 public commitmentCount;

    mapping(uint256 => Commitment) public commitments;

    event CommitmentCreated(
        uint256 indexed id,
        string title,
        string responsibleAgency,
        uint256 targetDate
    );
    event CommitmentUpdated(uint256 indexed id, Status status, bytes32 evidenceHash);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    modifier onlyOwner() {
        require(msg.sender == owner, "Not owner");
        _;
    }

    constructor() {
        owner = msg.sender;
        emit OwnershipTransferred(address(0), msg.sender);
    }

    function createCommitment(
        string memory _title,
        string memory _description,
        string memory _responsibleAgency,
        uint256 _targetDate
    ) external onlyOwner returns (uint256) {
        require(bytes(_title).length > 0, "Title required");
        require(_targetDate > 0, "Invalid target date");

        commitmentCount++;

        commitments[commitmentCount] = Commitment({
            title: _title,
            description: _description,
            responsibleAgency: _responsibleAgency,
            targetDate: _targetDate,
            status: Status.Pending,
            evidenceHash: bytes32(0),
            updatedAt: block.timestamp
        });

        emit CommitmentCreated(commitmentCount, _title, _responsibleAgency, _targetDate);

        return commitmentCount;
    }

    function updateCommitment(uint256 _id, Status _status, bytes32 _evidenceHash)
        external
        onlyOwner
    {
        require(_id > 0 && _id <= commitmentCount, "Commitment not found");

        Commitment storage commitment = commitments[_id];
        commitment.status = _status;
        commitment.evidenceHash = _evidenceHash;
        commitment.updatedAt = block.timestamp;

        emit CommitmentUpdated(_id, _status, _evidenceHash);
    }

    function getCommitment(uint256 _id) external view returns (Commitment memory) {
        require(_id > 0 && _id <= commitmentCount, "Commitment not found");
        return commitments[_id];
    }

    function transferOwnership(address _newOwner) external onlyOwner {
        require(_newOwner != address(0), "Zero address");
        emit OwnershipTransferred(owner, _newOwner);
        owner = _newOwner;
    }
}
