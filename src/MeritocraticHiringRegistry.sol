// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import "./OperatorPrivileges.sol";

/**
 * @title MeritocraticHiringRegistry
 * @notice Blind hiring based on cryptographic proof of skills, not connections.
 */
contract MeritocraticHiringRegistry {
    OperatorPrivileges public immutable privileges;

    struct Candidate {
        bytes32 credentialHash; // Hash of degree/TOR
        uint256 skillScore;     // e.g., Board Exam Rating or Skill Points
        bool isVerified;
    }

    struct Job {
        address employer;
        bytes32 requiredCredentialHash;
        uint256 minimumSkillScore;
        bool isOpen;
    }

    mapping(address => Candidate) public candidates;
    mapping(bytes32 => Job) public jobs;
    mapping(bytes32 => address[]) public applicants; // jobId => candidates
    mapping(bytes32 => mapping(address => bool)) public hasApplied;

    event CandidateVerified(address indexed candidate, bytes32 credentialHash, uint256 skillScore);
    event JobPosted(bytes32 indexed jobId, address indexed employer, uint256 minSkillScore);
    event ApplicationSubmitted(bytes32 indexed jobId, address indexed candidate);

    modifier onlyOperator() {
        require(privileges.isOperator(msg.sender), "Not authorized operator");
        _;
    }

    constructor(address _privileges) {
        require(_privileges != address(0), "privileges=0");
        privileges = OperatorPrivileges(_privileges);
    }

    /**
     * @notice Universities/CHED/TESDA verify the candidate's credentials.
     * @dev No name, no photo. Just cryptographic proof of achievement.
     */
    function verifyCandidate(address candidateWallet, bytes32 credentialHash, uint256 skillScore) external onlyOperator {
        candidates[candidateWallet] = Candidate({
            credentialHash: credentialHash,
            skillScore: skillScore,
            isVerified: true
        });
        emit CandidateVerified(candidateWallet, credentialHash, skillScore);
    }

    /**
     * @notice Employer posts a job requiring specific verified metrics.
     */
    function postJob(bytes32 jobId, bytes32 requiredCredentialHash, uint256 minSkillScore) external onlyOperator {
        require(!jobs[jobId].isOpen, "Job already open");
        jobs[jobId] = Job({
            employer: msg.sender,
            requiredCredentialHash: requiredCredentialHash,
            minimumSkillScore: minSkillScore,
            isOpen: true
        });
        emit JobPosted(jobId, msg.sender, minSkillScore);
    }

    /**
     * @notice Candidate applies. The contract AUTOMATICALLY filters out unqualified applicants.
     */
    function applyForJob(bytes32 jobId) external {
        Job memory j = jobs[jobId];
        Candidate memory c = candidates[msg.sender];

        require(j.isOpen, "Job is closed");
        require(c.isVerified, "Candidate not verified");
        require(!hasApplied[jobId][msg.sender], "Already applied");
        
        // THE BACKER KILLER: Strict cryptographic requirement
        require(c.credentialHash == j.requiredCredentialHash, "Missing required credential");
        require(c.skillScore >= j.minimumSkillScore, "Skill score below minimum");

        hasApplied[jobId][msg.sender] = true;
        applicants[jobId].push(msg.sender);
        
        emit ApplicationSubmitted(jobId, msg.sender);
    }

    function getQualifiedApplicants(bytes32 jobId) external view returns (address[] memory) {
        return applicants[jobId];
    }
}
