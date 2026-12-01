// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

contract CommunityDAO {
    struct Proposal {
        string description;
        uint256 voteCount;
        uint256 againstCount;
        uint256 deadline;
        bool executed;
        address proposer;
    }

    mapping(uint256 => Proposal) public proposals;
    mapping(address => bool) public isMember;
    mapping(uint256 => mapping(address => bool)) public hasVoted;

    address public owner;
    uint256 public proposalCount;
    uint256 public quorum = 1000;

    event ProposalCreated(uint256 indexed id, string description, address proposer);
    event Voted(uint256 indexed id, address voter, bool support);
    event ProposalExecuted(uint256 indexed id);
    event MemberAdded(address indexed member);
    event MemberRemoved(address indexed member);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    modifier onlyOwner() {
        require(msg.sender == owner, "Not owner");
        _;
    }

    constructor(address[] memory _initialMembers) {
        owner = msg.sender;
        for (uint256 i = 0; i < _initialMembers.length; i++) {
            require(_initialMembers[i] != address(0), "Zero address");
            isMember[_initialMembers[i]] = true;
        }
        emit OwnershipTransferred(address(0), msg.sender);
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

    function transferOwnership(address _newOwner) external onlyOwner {
        require(_newOwner != address(0), "Zero address");
        emit OwnershipTransferred(owner, _newOwner);
        owner = _newOwner;
    }

    function createProposal(string memory _description) external {
        require(isMember[msg.sender], "Not a member");
        proposalCount++;
        proposals[proposalCount] = Proposal({
            description: _description,
            voteCount: 0,
            againstCount: 0,
            deadline: block.timestamp + 7 days,
            executed: false,
            proposer: msg.sender
        });
        emit ProposalCreated(proposalCount, _description, msg.sender);
    }

    function vote(uint256 _proposalId, bool _support) external {
        require(isMember[msg.sender], "Not a member");
        require(!hasVoted[_proposalId][msg.sender], "Already voted");
        require(block.timestamp < proposals[_proposalId].deadline, "Voting ended");
        require(!proposals[_proposalId].executed, "Already executed");

        hasVoted[_proposalId][msg.sender] = true;

        if (_support) {
            proposals[_proposalId].voteCount++;
        } else {
            proposals[_proposalId].againstCount++;
        }

        emit Voted(_proposalId, msg.sender, _support);
    }

    function executeProposal(uint256 _proposalId) external {
        Proposal storage proposal = proposals[_proposalId];

        require(!proposal.executed, "Already executed");
        require(block.timestamp > proposal.deadline, "Voting not ended");
        require(proposal.voteCount + proposal.againstCount >= quorum, "Quorum not met");
        require(proposal.voteCount > proposal.againstCount, "Proposal rejected");

        proposal.executed = true;
        emit ProposalExecuted(_proposalId);
    }

    function getProposal(uint256 _proposalId) external view returns (Proposal memory) {
        return proposals[_proposalId];
    }
}
