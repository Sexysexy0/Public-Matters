// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./OperatorPrivilegesV2.sol";

contract WageOrderComplianceRegistry {
    enum ComplianceStatus { Unknown, Compliant, NonCompliant, UnderReview }

    struct WageOrder {
        string region;
        string orderNumber;
        uint256 oldMinimum;
        uint256 newMinimum;
        uint256 increaseAmount;
        uint64 effectiveDate;
        bool active;
    }

    struct Employer {
        string name;
        string region;
        ComplianceStatus status;
        uint256 reportedWorkers;
        uint256 totalUnpaidWages;
        uint256 complaintCount;
        uint64 lastUpdated;
    }

    struct Complaint {
        bytes32 complaintId;
        bytes32 employerId;
        bytes32 evidenceHash;
        uint256 unpaidAmount;
        uint64 filedAt;
        bool resolved;
    }

    OperatorPrivilegesV2 public immutable privileges;

    mapping(bytes32 => WageOrder) public wageOrders;
    mapping(bytes32 => Employer) public employers;
    mapping(bytes32 => Complaint) public complaints;
    mapping(bytes32 => bytes32[]) public employerComplaints;

    uint256 public orderCount;
    uint256 public complaintCount;

    error Unauthorized();
    error InvalidInput();
    error NotFound();

    event WageOrderRegistered(bytes32 indexed orderId, string region, uint256 newMinimum, uint64 effectiveDate);
    event EmployerRegistered(bytes32 indexed employerId, string name, string region);
    event ComplianceUpdated(bytes32 indexed employerId, ComplianceStatus status);
    event ComplaintFiled(bytes32 indexed complaintId, bytes32 indexed employerId, uint256 unpaidAmount);
    event ComplaintResolved(bytes32 indexed complaintId, uint256 doubleIndemnity);

    modifier onlyOperator() {
        if (!privileges.isOperator(msg.sender)) revert Unauthorized();
        _;
    }

    constructor(address _privileges) {
        if (_privileges == address(0)) revert Unauthorized();
        privileges = OperatorPrivilegesV2(_privileges);
    }

    function registerWageOrder(
        string calldata _region,
        string calldata _orderNumber,
        uint256 _oldMinimum,
        uint256 _newMinimum,
        uint64 _effectiveDate
    ) external onlyOperator returns (bytes32 orderId) {
        if (_newMinimum <= _oldMinimum) revert InvalidInput();
        orderId = keccak256(abi.encode(_region, _orderNumber));
        wageOrders[orderId] = WageOrder({
            region: _region,
            orderNumber: _orderNumber,
            oldMinimum: _oldMinimum,
            newMinimum: _newMinimum,
            increaseAmount: _newMinimum - _oldMinimum,
            effectiveDate: _effectiveDate,
            active: true
        });
        orderCount++;
        emit WageOrderRegistered(orderId, _region, _newMinimum, _effectiveDate);
    }

    function registerEmployer(bytes32 _employerId, string calldata _name, string calldata _region)
        external onlyOperator
    {
        if (_employerId == bytes32(0)) revert InvalidInput();
        employers[_employerId] = Employer({
            name: _name,
            region: _region,
            status: ComplianceStatus.Unknown,
            reportedWorkers: 0,
            totalUnpaidWages: 0,
            complaintCount: 0,
            lastUpdated: uint64(block.timestamp)
        });
        emit EmployerRegistered(_employerId, _name, _region);
    }

    function updateCompliance(bytes32 _employerId, ComplianceStatus _status) external onlyOperator {
        Employer storage e = employers[_employerId];
        if (bytes(e.name).length == 0) revert NotFound();
        e.status = _status;
        e.lastUpdated = uint64(block.timestamp);
        emit ComplianceUpdated(_employerId, _status);
    }

    function fileComplaint(bytes32 _employerId, bytes32 _evidenceHash, uint256 _unpaidAmount)
        external returns (bytes32 complaintId)
    {
        Employer storage e = employers[_employerId];
        if (bytes(e.name).length == 0) revert NotFound();
        if (_evidenceHash == bytes32(0) || _unpaidAmount == 0) revert InvalidInput();

        complaintId = keccak256(abi.encodePacked(_employerId, msg.sender, block.timestamp, complaintCount));
        complaints[complaintId] = Complaint({
            complaintId: complaintId,
            employerId: _employerId,
            evidenceHash: _evidenceHash,
            unpaidAmount: _unpaidAmount,
            filedAt: uint64(block.timestamp),
            resolved: false
        });
        employerComplaints[_employerId].push(complaintId);
        e.complaintCount++;
        e.totalUnpaidWages += _unpaidAmount;
        complaintCount++;
        emit ComplaintFiled(complaintId, _employerId, _unpaidAmount);
    }

    function resolveComplaint(bytes32 _complaintId) external onlyOperator returns (uint256 doubleIndemnity) {
        Complaint storage c = complaints[_complaintId];
        if (c.complaintId == bytes32(0)) revert NotFound();
        if (c.resolved) revert InvalidInput();

        doubleIndemnity = c.unpaidAmount * 2;
        c.resolved = true;
        emit ComplaintResolved(_complaintId, doubleIndemnity);
    }

    function getEmployerComplaints(bytes32 _employerId) external view returns (bytes32[] memory) {
        return employerComplaints[_employerId];
    }
}
