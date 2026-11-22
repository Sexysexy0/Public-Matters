// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import "./OperatorPrivileges.sol";

/**
 * @title TechCouncilGovernance
 * @notice A meritocratic council for technology policy. 
 *         Voting power is based on verifiable technical contributions (proof of work), 
 *         not political appointment.
 */
contract TechCouncilGovernance {
    OperatorPrivileges public immutable privileges;

    struct Expert {
        bytes32 proofOfWorkHash; // Hash of GitHub repo, deployed contract, or published paper
        uint256 expertiseScore;  // Weight of their vote
        bool isVerified;
    }

    struct Proposal {
        bytes32 id;
        bytes32 policyDetailsHash;
        uint256 votesFor;
        uint256 votesAgainst;
        bool executed;
    }

    mapping(address => Expert) public experts;
    mapping(bytes32 => Proposal) public proposals;
    mapping(bytes32 => mapping(address => bool)) public hasVoted;
    
    uint256 public totalProposals;

    event ExpertVerified(address indexed expert, bytes32 proofOfWorkHash, uint256 expertiseScore);
    event ProposalCreated(bytes32 indexed proposalId, bytes32 policyDetailsHash);
    event PolicyVoted(bytes32 indexed proposalId, address indexed expert, uint256 weight, bool support);
    event PolicyExecuted(bytes32 indexed proposalId, bool passed);

    modifier onlyOperator() {
        require(privileges.isOperator(msg.sender), "Not authorized operator");
        _;
    }

    constructor(address _privileges) {
        require(_privileges != address(0), "privileges=0");
        privileges = OperatorPrivileges(_privileges);
    }

    /**
     * @notice Register an expert based on cryptographic proof of their work.
     * @param expertAddress The wallet of the tech expert.
     * @param proofOfWorkHash Hash of their top repository or deployed smart contract.
     * @param expertiseScore Initial score based on their contribution.
     */
    function verifyExpert(address expertAddress, bytes32 proofOfWorkHash, uint256 expertiseScore) external onlyOperator {
        require(!experts[expertAddress].isVerified, "Already verified");
        experts[expertAddress] = Expert({
            proofOfWorkHash: proofOfWorkHash,
            expertiseScore: expertiseScore,
            isVerified: true
        });
        emit ExpertVerified(expertAddress, proofOfWorkHash, expertiseScore);
    }

    function createProposal(bytes32 proposalId, bytes32 policyDetailsHash) external onlyOperator {
        require(proposals[proposalId].id == bytes32(0), "Proposal exists");
        proposals[proposalId] = Proposal({
            id: proposalId,
            policyDetailsHash: policyDetailsHash,
            votesFor: 0,
            votesAgainst: 0,
            executed: false
        });
        totalProposals++;
        emit ProposalCreated(proposalId, policyDetailsHash);
    }

    /**
     * @notice Experts vote on tech policy. Weight is their expertise score.
     */
    function voteOnPolicy(bytes32 proposalId, bool support) external {
        require(experts[msg.sender].isVerified, "Not a verified expert");
        require(!hasVoted[proposalId][msg.sender], "Already voted");
        require(!proposals[proposalId].executed, "Proposal already executed");

        hasVoted[proposalId][msg.sender] = true;
        uint256 weight = experts[msg.sender].expertiseScore;

        if (support) {
            proposals[proposalId].votesFor += weight;
        } else {
            proposals[proposalId].votesAgainst += weight;
        }

        emit PolicyVoted(proposalId, msg.sender, weight, support);
    }

    function getProposal(bytes32 proposalId) external view returns (Proposal memory) {
        return proposals[proposalId];
    }

    function executeProposal(bytes32 proposalId) external onlyOperator {
        Proposal storage p = proposals[proposalId];
        require(!p.executed, "Already executed");
        
        p.executed = true;
        bool passed = p.votesFor > p.votesAgainst;
        emit PolicyExecuted(proposalId, passed);
    }
}
