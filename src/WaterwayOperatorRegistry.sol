// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract WaterwayOperatorRegistry {
    struct Operator {
        bytes32 name;
        bytes32 licenseNumber;
        bytes32 routeId;
        bool verified;
        bool safetyCertified;
        uint64 certificationDate;
        uint256 inspectionCount;
        uint64 lastInspection;
        bool active;
    }

    struct Route {
        bytes32 name;
        bytes32 origin;
        bytes32 destination;
        uint256 fareCentavos;
        uint256 capacity;
        bool active;
    }

    address public privileges;
    uint256 public operatorCount;
    uint256 public routeCount;
    uint256 public totalRidership;

    mapping(bytes32 => Operator) public operators;
    mapping(bytes32 => Route) public routes;
    mapping(bytes32 => uint256) public routeRidership;
    mapping(bytes32 => bool) public operatorExists;
    mapping(bytes32 => bool) public routeExists;

    event OperatorRegistered(bytes32 indexed operatorId, bytes32 name);
    event OperatorVerified(bytes32 indexed operatorId);
    event SafetyCertified(bytes32 indexed operatorId, uint64 certificationDate);
    event InspectionRecorded(bytes32 indexed operatorId, bool passed, uint64 timestamp);
    event RouteRegistered(bytes32 indexed routeId, uint256 fareCentavos, uint256 capacity);
    event RidershipRecorded(bytes32 indexed routeId, uint256 passengers, uint256 cumulative);

    modifier onlyPrivileges() {
        require(msg.sender == privileges, "not authorized");
        _;
    }

    constructor(address _privileges) {
        require(_privileges != address(0), "zero privileges");
        privileges = _privileges;
    }

    function registerOperator(bytes32 operatorId, bytes32 name, bytes32 licenseNumber, bytes32 routeId) external onlyPrivileges {
        require(!operatorExists[operatorId], "operator exists");
        require(routeExists[routeId], "route missing");
        operators[operatorId] = Operator(name, licenseNumber, routeId, false, false, 0, 0, 0, true);
        operatorExists[operatorId] = true;
        operatorCount++;
        emit OperatorRegistered(operatorId, name);
    }

    function verifyOperator(bytes32 operatorId) external onlyPrivileges {
        require(operatorExists[operatorId], "no operator");
        operators[operatorId].verified = true;
        emit OperatorVerified(operatorId);
    }

    function certifySafety(bytes32 operatorId, uint64 certificationDate) external onlyPrivileges {
        require(operatorExists[operatorId], "no operator");
        operators[operatorId].safetyCertified = true;
        operators[operatorId].certificationDate = certificationDate;
        emit SafetyCertified(operatorId, certificationDate);
    }

    function recordInspection(bytes32 operatorId, bool passed) external onlyPrivileges {
        require(operatorExists[operatorId], "no operator");
        Operator storage op = operators[operatorId];
        op.inspectionCount++;
        op.lastInspection = uint64(block.timestamp);
        if (!passed) op.active = false;
        emit InspectionRecorded(operatorId, passed, uint64(block.timestamp));
    }

    function registerRoute(bytes32 routeId, bytes32 name, bytes32 origin, bytes32 destination, uint256 fareCentavos, uint256 capacity) external onlyPrivileges {
        require(!routeExists[routeId], "route exists");
        routes[routeId] = Route(name, origin, destination, fareCentavos, capacity, true);
        routeExists[routeId] = true;
        routeCount++;
        emit RouteRegistered(routeId, fareCentavos, capacity);
    }

    function recordRidership(bytes32 routeId, uint256 passengers) external onlyPrivileges {
        require(routeExists[routeId], "route missing");
        routeRidership[routeId] += passengers;
        totalRidership += passengers;
        emit RidershipRecorded(routeId, passengers, routeRidership[routeId]);
    }

    function isCompliant(bytes32 operatorId) external view returns (bool) {
        Operator storage op = operators[operatorId];
        return op.verified && op.safetyCertified && op.active;
    }
}
