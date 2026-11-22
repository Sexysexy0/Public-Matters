// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IOperatorPrivileges {
    function isOperator(address account) external view returns (bool);
}

/// @title AnonymousBallotShield
/// @notice Anonymous voting system with commitment-reveal pattern.
///         Voters commit a hash of their vote first, then reveal later.
///         Prevents vote buying and coercion.
contract AnonymousBallotShield {
    enum BallotStatus { Open, Revealed, Closed }

    struct Ballot {
        string question;
        uint256 commitDeadline;
        uint256 revealDeadline;
        uint256 yesVotes;
        uint256 noVotes;
        BallotStatus status;
    }

    IOperatorPrivileges public immutable operatorPrivileges;

    uint256 public ballotCount;

    mapping(uint256 => Ballot) public ballots;
    mapping(uint256 => mapping(address => bytes32)) public commitments;
    mapping(uint256 => mapping(address => bool)) public hasRevealed;

    event BallotCreated(uint256 indexed ballotId, string question, uint256 commitDeadline, uint256 revealDeadline);
    event VoteCommitted(uint256 indexed ballotId, address indexed voter, bytes32 commitment);
    event VoteRevealed(uint256 indexed ballotId, address indexed voter, bool support);
    event BallotClosed(uint256 indexed ballotId, uint256 yesVotes, uint256 noVotes);

    error NotOperator();
    error NotOpen();
    error CommitDeadlinePassed();
    error RevealDeadlinePassed();
error RevealDeadlineNotPassed();
    error AlreadyCommitted();
    error AlreadyRevealed();
    error InvalidCommitment();
    error NotCommitPhase();
    error NotRevealPhase();

    modifier onlyOperator() {
        if (!operatorPrivileges.isOperator(msg.sender)) revert NotOperator();
        _;
    }

    constructor(address _operatorPrivileges) {
        operatorPrivileges = IOperatorPrivileges(_operatorPrivileges);
    }

    /// @notice Operator creates a new ballot with commit and reveal deadlines.
    function createBallot(string calldata question, uint256 commitDuration, uint256 revealDuration)
        external onlyOperator returns (uint256 ballotId)
    {
        ballotId = ballotCount++;
        ballots[ballotId] = Ballot({
            question: question,
            commitDeadline: block.timestamp + commitDuration,
            revealDeadline: block.timestamp + commitDuration + revealDuration,
            yesVotes: 0,
            noVotes: 0,
            status: BallotStatus.Open
        });
        emit BallotCreated(ballotId, question, block.timestamp + commitDuration, block.timestamp + commitDuration + revealDuration);
    }

    /// @notice Voter commits a hash of their vote (prevents vote buying).
    function commitVote(uint256 ballotId, bytes32 commitment) external {
        Ballot storage b = ballots[ballotId];
        if (b.status != BallotStatus.Open) revert NotOpen();
        if (block.timestamp > b.commitDeadline) revert CommitDeadlinePassed();
        if (commitments[ballotId][msg.sender] != bytes32(0)) revert AlreadyCommitted();

        commitments[ballotId][msg.sender] = commitment;
        emit VoteCommitted(ballotId, msg.sender, commitment);
    }

    /// @notice Voter reveals their vote (hash must match commitment).
    function revealVote(uint256 ballotId, bool support, bytes32 salt) external {
        Ballot storage b = ballots[ballotId];
        if (b.status != BallotStatus.Open) revert NotOpen();
        if (block.timestamp <= b.commitDeadline) revert NotRevealPhase();
        if (block.timestamp > b.revealDeadline) revert RevealDeadlinePassed();
        if (hasRevealed[ballotId][msg.sender]) revert AlreadyRevealed();

        bytes32 commitment = commitments[ballotId][msg.sender];
        bytes32 computed = keccak256(abi.encodePacked(support, salt));
        if (computed != commitment) revert InvalidCommitment();

        hasRevealed[ballotId][msg.sender] = true;
        if (support) {
            b.yesVotes++;
        } else {
            b.noVotes++;
        }
        emit VoteRevealed(ballotId, msg.sender, support);
    }

    /// @notice Operator closes a ballot after reveal deadline.
    function closeBallot(uint256 ballotId) external onlyOperator {
        Ballot storage b = ballots[ballotId];
        if (b.status != BallotStatus.Open) revert NotOpen();
        if (block.timestamp <= b.revealDeadline) revert RevealDeadlineNotPassed();

        b.status = BallotStatus.Closed;
        emit BallotClosed(ballotId, b.yesVotes, b.noVotes);
    }
}
