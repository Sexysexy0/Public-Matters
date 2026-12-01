// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title ArcadeGovernance
/// @notice Gamified voting system with member-only proposals and quorum.
contract ArcadeGovernance {
    struct Proposal {
        uint256 id;
        string description;
        uint256 votesFor;
        uint256 votesAgainst;
        bool executed;
    }

    mapping(uint256 => Proposal) public proposals;
    mapping(uint256 => mapping(address => bool)) public hasVoted;
    mapping(address => bool) public isMember;

    address public owner;
    uint256 public nextProposalId;
    uint256 public quorum = 3;

    event ProposalCreated(uint256 id, string description);
    event Voted(uint256 id, address voter, bool support);
    event Executed(uint256 id);
    event MemberAdded(address indexed member);
    event MemberRemoved(address indexed member);

    modifier onlyOwner() {
        require(msg.sender == owner, "Not owner");
        _;
    }

    modifier onlyMember() {
        require(isMember[msg.sender], "Not a member");
        _;
    }

    constructor() {
        owner = msg.sender;
        isMember[msg.sender] = true;
    }

    function addMember(address _member) external onlyOwner {
        require(_member != address(0), "Zero address");
        require(!isMember[_member], "Already a member");
        isMember[_member] = true;
        emit MemberAdded(_member);
    }

    function removeMember(address _member) external onlyOwner {
        require(isMember[_member], "Not a member");
        isMember[_member] = false;
        emit MemberRemoved(_member);
    }

    function setQuorum(uint256 _quorum) external onlyOwner {
        require(_quorum > 0, "Invalid quorum");
        quorum = _quorum;
    }

    function createProposal(string memory description) external onlyMember {
        proposals[nextProposalId] = Proposal(nextProposalId, description, 0, 0, false);
        emit ProposalCreated(nextProposalId, description);
        nextProposalId++;
    }

    function vote(uint256 id, bool support) external onlyMember {
        Proposal storage p = proposals[id];
        require(!p.executed, "Already executed");
        require(!hasVoted[id][msg.sender], "Already voted");

        hasVoted[id][msg.sender] = true;

        if (support) {
            p.votesFor++;
        } else {
            p.votesAgainst++;
        }

        emit Voted(id, msg.sender, support);
    }

    function execute(uint256 id) external {
        Proposal storage p = proposals[id];
        require(!p.executed, "Already executed");
        require(p.votesFor + p.votesAgainst >= quorum, "Quorum not met");
        require(p.votesFor > p.votesAgainst, "Game Over");

        p.executed = true;
        emit Executed(id);
    }
}
