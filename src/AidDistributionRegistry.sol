// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract AidDistributionRegistry {
    struct Program {
        bytes32 name;
        uint256 allocationPerHousehold;
        uint256 totalBudget;
        uint256 totalDistributed;
        uint256 claimCount;
        bool active;
    }

    struct Beneficiary {
        bytes32 householdId;
        bytes32 barangay;
        bool registered;
        uint64 registeredAt;
    }

    address public privileges;
    uint256 public programCount;
    uint256 public beneficiaryCount;

    mapping(bytes32 => Program) public programs;
    mapping(bytes32 => Beneficiary) public beneficiaries;
    mapping(bytes32 => bool) public programExists;
    mapping(bytes32 => bool) public beneficiaryExists;
    mapping(bytes32 => mapping(bytes32 => bool)) public hasClaimed;

    event ProgramCreated(bytes32 indexed programId, bytes32 name, uint256 allocationPerHousehold, uint256 totalBudget);
    event BeneficiaryRegistered(bytes32 indexed beneficiaryId, bytes32 barangay);
    event AidDistributed(bytes32 indexed programId, bytes32 indexed beneficiaryId, uint256 amount);
    event ProgramClosed(bytes32 indexed programId);

    modifier onlyPrivileges() {
        require(msg.sender == privileges, "not authorized");
        _;
    }

    constructor(address _privileges) {
        require(_privileges != address(0), "zero privileges");
        privileges = _privileges;
    }

    function createProgram(bytes32 programId, bytes32 name, uint256 allocationPerHousehold, uint256 totalBudget) external onlyPrivileges {
        require(!programExists[programId], "program exists");
        require(allocationPerHousehold > 0, "zero allocation");
        programs[programId] = Program(name, allocationPerHousehold, totalBudget, 0, 0, true);
        programExists[programId] = true;
        programCount++;
        emit ProgramCreated(programId, name, allocationPerHousehold, totalBudget);
    }

    function registerBeneficiary(bytes32 beneficiaryId, bytes32 householdId, bytes32 barangay) external onlyPrivileges {
        require(!beneficiaryExists[beneficiaryId], "beneficiary exists");
        beneficiaries[beneficiaryId] = Beneficiary(householdId, barangay, true, uint64(block.timestamp));
        beneficiaryExists[beneficiaryId] = true;
        beneficiaryCount++;
        emit BeneficiaryRegistered(beneficiaryId, barangay);
    }

    function distributeAid(bytes32 programId, bytes32 beneficiaryId) external onlyPrivileges {
        require(programExists[programId], "no program");
        require(beneficiaryExists[beneficiaryId], "no beneficiary");
        Program storage p = programs[programId];
        require(p.active, "program closed");
        require(!hasClaimed[programId][beneficiaryId], "already claimed");
        Beneficiary storage b = beneficiaries[beneficiaryId];
        require(!hasClaimed[programId][b.householdId], "household already claimed");
        uint256 amount = p.allocationPerHousehold;
        require(p.totalDistributed + amount <= p.totalBudget, "budget exceeded");
        hasClaimed[programId][beneficiaryId] = true;
        hasClaimed[programId][b.householdId] = true;
        p.totalDistributed += amount;
        p.claimCount++;
        emit AidDistributed(programId, beneficiaryId, amount);
    }

    function closeProgram(bytes32 programId) external onlyPrivileges {
        require(programExists[programId], "no program");
        programs[programId].active = false;
        emit ProgramClosed(programId);
    }

    function remainingBudget(bytes32 programId) external view returns (uint256) {
        Program storage p = programs[programId];
        return p.totalBudget - p.totalDistributed;
    }
}
