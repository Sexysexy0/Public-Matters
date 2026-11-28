// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IOperatorPrivileges {
    function isOperator(address) external view returns (bool);
}

contract TenureRewardRegistry {
    error Unauthorized();
    error AlreadyRegistered();
    error NotRegistered();
    error AlreadyRegular();
    error NotYetEligible();
    error NoBonusDue();

    IOperatorPrivileges public immutable privileges;

    struct EmployeeRecord {
        bytes32 employerId;
        uint64 hireDate;
        uint64 regularizedDate;
        uint256 baseWage;
        uint256 totalBonusPaid;
        uint64 lastClaimYear;
        bool active;
    }

    mapping(bytes32 => EmployeeRecord) public employees;
    mapping(bytes32 => uint256) public employerLoyaltyScore;
    mapping(bytes32 => uint256) public employerHeadcount;
    mapping(bytes32 => uint256) public employerRegularCount;
    uint256 public employeeCount;

    event EmployeeRegistered(bytes32 indexed employeeId, bytes32 indexed employerId, uint256 baseWage, uint64 hireDate);
    event EmployeeRegularized(bytes32 indexed employeeId, uint64 regularizedDate);
    event BonusClaimed(bytes32 indexed employeeId, uint256 amount, uint256 yearsOfService);

    modifier onlyOperator() {
        if (!privileges.isOperator(msg.sender)) revert Unauthorized();
        _;
    }

    constructor(address _privileges) {
        if (_privileges == address(0)) revert Unauthorized();
        privileges = IOperatorPrivileges(_privileges);
    }

    function registerEmployee(bytes32 employeeId, bytes32 employerId, uint256 baseWage, uint64 hireDate) external onlyOperator {
        if (employees[employeeId].hireDate != 0) revert AlreadyRegistered();
        employees[employeeId] = EmployeeRecord(employerId, hireDate, 0, baseWage, 0, 0, true);
        employeeCount++;
        employerHeadcount[employerId]++;
        emit EmployeeRegistered(employeeId, employerId, baseWage, hireDate);
    }

    function regularizeEmployee(bytes32 employeeId) external onlyOperator {
        EmployeeRecord storage e = employees[employeeId];
        if (e.hireDate == 0) revert NotRegistered();
        if (e.regularizedDate != 0) revert AlreadyRegular();
        e.regularizedDate = uint64(block.timestamp);
        employerRegularCount[e.employerId]++;
        employerLoyaltyScore[e.employerId] += 10;
        emit EmployeeRegularized(employeeId, e.regularizedDate);
    }

    function tierPercent(uint256 yearsOfService_) public pure returns (uint256) {
        if (yearsOfService_ >= 15) return 15;
        if (yearsOfService_ >= 10) return 12;
        if (yearsOfService_ >= 5) return 8;
        if (yearsOfService_ >= 3) return 5;
        if (yearsOfService_ >= 1) return 2;
        return 0;
    }

    function yearsOfService(bytes32 employeeId) public view returns (uint256) {
        EmployeeRecord storage e = employees[employeeId];
        if (e.hireDate == 0) return 0;
        return (block.timestamp - e.hireDate) / 365 days;
    }

    function pendingBonus(bytes32 employeeId) public view returns (uint256) {
        EmployeeRecord storage e = employees[employeeId];
        if (e.hireDate == 0) return 0;
        uint256 pct = tierPercent(yearsOfService(employeeId));
        if (pct == 0) return 0;
        return (e.baseWage * pct * 365) / 100;
    }

    function claimAnnualBonus(bytes32 employeeId) external onlyOperator returns (uint256) {
        EmployeeRecord storage e = employees[employeeId];
        if (e.hireDate == 0) revert NotRegistered();
        uint256 yrs = yearsOfService(employeeId);
        uint256 pct = tierPercent(yrs);
        if (pct == 0) revert NotYetEligible();
        uint256 currentYear = block.timestamp / 365 days;
        if (e.lastClaimYear == currentYear) revert NoBonusDue();
        uint256 amount = (e.baseWage * pct * 365) / 100;
        e.lastClaimYear = uint64(currentYear);
        e.totalBonusPaid += amount;
        emit BonusClaimed(employeeId, amount, yrs);
        return amount;
    }

    function getEmployerScore(bytes32 employerId) external view returns (uint256 score, uint256 headcount, uint256 regularCount) {
        return (employerLoyaltyScore[employerId], employerHeadcount[employerId], employerRegularCount[employerId]);
    }
}
