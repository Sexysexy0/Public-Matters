// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IOperatorPrivileges {
    function isOperator(address) external view returns (bool);
}

contract ProcurementTransparencyRegistry {
    error Unauthorized();
    error AlreadyRegistered();
    error NotRegistered();
    error InvalidAmount();
    error OverBudget();
    error ProjectClosed();

    IOperatorPrivileges public immutable privileges;

    enum ProjectStatus { Planned, Ongoing, Completed, Flagged, Cancelled }

    struct Contractor {
        string name;
        string registrationNo;
        bool verified;
        uint256 totalAwarded;
        uint256 projectCount;
    }

    struct Project {
        bytes32 contractorId;
        string agency;
        string description;
        string location;
        uint256 budget;
        uint256 disbursed;
        uint64 startDate;
        uint64 completionDate;
        ProjectStatus status;
        bool hasMilestoneEvidence;
    }

    mapping(bytes32 => Contractor) public contractors;
    mapping(bytes32 => Project) public projects;
    mapping(string => uint256) public agencySpend;

    uint256 public contractorCount;
    uint256 public projectCount;
    uint256 public totalBudget;
    uint256 public totalDisbursed;

    event ContractorRegistered(bytes32 indexed contractorId, string name, bool verified);
    event ProjectRegistered(bytes32 indexed projectId, bytes32 indexed contractorId, string agency, uint256 budget);
    event DisbursementRecorded(bytes32 indexed projectId, uint256 amount, uint256 totalDisbursed);
    event ProjectCompleted(bytes32 indexed projectId, bool hasEvidence);
    event ProjectFlagged(bytes32 indexed projectId, string reason);

    modifier onlyOperator() {
        if (!privileges.isOperator(msg.sender)) revert Unauthorized();
        _;
    }

    constructor(address _privileges) {
        if (_privileges == address(0)) revert Unauthorized();
        privileges = IOperatorPrivileges(_privileges);
    }

    function registerContractor(bytes32 contractorId, string calldata name, string calldata registrationNo, bool verified) external onlyOperator {
        if (bytes(contractors[contractorId].name).length != 0) revert AlreadyRegistered();
        contractors[contractorId] = Contractor(name, registrationNo, verified, 0, 0);
        contractorCount++;
        emit ContractorRegistered(contractorId, name, verified);
    }

    function registerProject(
        bytes32 projectId,
        bytes32 contractorId,
        string calldata agency,
        string calldata description,
        string calldata location,
        uint256 budget,
        uint64 startDate
    ) external onlyOperator {
        if (bytes(projects[projectId].agency).length != 0) revert AlreadyRegistered();
        if (bytes(contractors[contractorId].name).length == 0) revert NotRegistered();
        if (budget == 0) revert InvalidAmount();

        projects[projectId] = Project(contractorId, agency, description, location, budget, 0, startDate, 0, ProjectStatus.Ongoing, false);
        contractors[contractorId].totalAwarded += budget;
        contractors[contractorId].projectCount++;
        agencySpend[agency] += budget;
        projectCount++;
        totalBudget += budget;

        emit ProjectRegistered(projectId, contractorId, agency, budget);
    }

    function recordDisbursement(bytes32 projectId, uint256 amount) external onlyOperator {
        Project storage p = projects[projectId];
        if (bytes(p.agency).length == 0) revert NotRegistered();
        if (p.status == ProjectStatus.Completed || p.status == ProjectStatus.Cancelled) revert ProjectClosed();
        if (amount == 0) revert InvalidAmount();
        if (p.disbursed + amount > p.budget) revert OverBudget();

        p.disbursed += amount;
        totalDisbursed += amount;
        emit DisbursementRecorded(projectId, amount, p.disbursed);
    }

    function completeProject(bytes32 projectId, bool hasEvidence) external onlyOperator {
        Project storage p = projects[projectId];
        if (bytes(p.agency).length == 0) revert NotRegistered();
        p.completionDate = uint64(block.timestamp);
        p.hasMilestoneEvidence = hasEvidence;
        p.status = hasEvidence ? ProjectStatus.Completed : ProjectStatus.Flagged;
        emit ProjectCompleted(projectId, hasEvidence);
    }

    function flagProject(bytes32 projectId, string calldata reason) external onlyOperator {
        Project storage p = projects[projectId];
        if (bytes(p.agency).length == 0) revert NotRegistered();
        p.status = ProjectStatus.Flagged;
        emit ProjectFlagged(projectId, reason);
    }

    function contractorConcentration(bytes32 contractorId) external view returns (uint256 shareBps) {
        if (totalBudget == 0) return 0;
        return (contractors[contractorId].totalAwarded * 10000) / totalBudget;
    }

    function ghostProjectRisk(bytes32 projectId) external view returns (bool) {
        Project storage p = projects[projectId];
        return p.status == ProjectStatus.Flagged || (p.status == ProjectStatus.Completed && !p.hasMilestoneEvidence);
    }
}
