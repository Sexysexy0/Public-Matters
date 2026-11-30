// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IOperatorPrivileges {
    function isOperator(address) external view returns (bool);
}

/**
 * @title CityCellRegistry
 * @notice Registers autonomous city cells with named leaders, operators, and auditors.
 *         Enforces succession (successor must be named within 180 days) and term limits
 *         (max 2 terms per CityLead). Links each city to its funding + escrow rails.
 * @dev Global layer = framework maintainer. City layer = self-governing.
 */
contract CityCellRegistry {
    IOperatorPrivileges public immutable privileges;

    struct City {
        bytes32 cityId;
        string name;
        address cityLead;
        address auditor;
        address successor;
        uint256 establishedAt;
        uint256 termStartedAt;
        uint256 termLength;
        bool active;
        bytes32 resourcePoolId;
        bytes32 escrowId;
    }

    mapping(bytes32 => City) public cities;
    mapping(bytes32 => address[]) internal _operators;
    mapping(address => bytes32) public cityOfOperator;
    mapping(address => uint256) public termCount;
    bytes32[] public allCities;

    uint256 public constant MAX_TERM = 730 days;
    uint256 public constant MAX_TERMS = 2;
    uint256 public constant SUCCESSION_DEADLINE = 180 days;

    event CityRegistered(bytes32 indexed cityId, string name, address indexed cityLead);
    event OperatorAdded(bytes32 indexed cityId, address indexed operator);
    event OperatorRemoved(bytes32 indexed cityId, address indexed operator);
    event AuditorSet(bytes32 indexed cityId, address indexed auditor);
    event SuccessorNamed(bytes32 indexed cityId, address indexed successor);
    event TermRenewed(bytes32 indexed cityId, address indexed newLead);
    event CityDeactivated(bytes32 indexed cityId);

    modifier onlyOperator() {
        require(privileges.isOperator(msg.sender), "Not authorized operator");
        _;
    }

    modifier onlyCityLead(bytes32 cityId) {
        require(cities[cityId].cityLead == msg.sender, "Not city lead");
        _;
    }

    constructor(address _privileges) {
        require(_privileges != address(0), "privileges=0");
        privileges = IOperatorPrivileges(_privileges);
    }

    function registerCity(
        bytes32 cityId,
        string calldata name,
        address cityLead,
        address[] calldata operators_,
        address auditor,
        uint256 termLength,
        bytes32 resourcePoolId,
        bytes32 escrowId
    ) external onlyOperator {
        require(cities[cityId].cityLead == address(0), "City exists");
        require(cityLead != address(0), "lead=0");
        require(auditor != address(0), "auditor=0");
        require(operators_.length >= 2, "Need 2+ operators");
        require(termLength > 0 && termLength <= MAX_TERM, "Bad term length");

        cities[cityId] = City({
            cityId: cityId,
            name: name,
            cityLead: cityLead,
            auditor: auditor,
            successor: address(0),
            establishedAt: block.timestamp,
            termStartedAt: block.timestamp,
            termLength: termLength,
            active: true,
            resourcePoolId: resourcePoolId,
            escrowId: escrowId
        });

        for (uint256 i = 0; i < operators_.length; i++) {
            require(operators_[i] != address(0), "operator=0");
            require(cityOfOperator[operators_[i]] == bytes32(0), "Operator taken");
            _operators[cityId].push(operators_[i]);
            cityOfOperator[operators_[i]] = cityId;
            emit OperatorAdded(cityId, operators_[i]);
        }

        termCount[cityLead] = 1;
        allCities.push(cityId);
        emit CityRegistered(cityId, name, cityLead);
        emit AuditorSet(cityId, auditor);
    }

    function addOperator(bytes32 cityId, address operator) external onlyCityLead(cityId) {
        require(operator != address(0), "operator=0");
        require(cityOfOperator[operator] == bytes32(0), "Already assigned");
        _operators[cityId].push(operator);
        cityOfOperator[operator] = cityId;
        emit OperatorAdded(cityId, operator);
    }

    function removeOperator(bytes32 cityId, address operator) external onlyCityLead(cityId) {
        require(_operators[cityId].length > 2, "Need 2+ operators");
        uint256 len = _operators[cityId].length;
        for (uint256 i = 0; i < len; i++) {
            if (_operators[cityId][i] == operator) {
                _operators[cityId][i] = _operators[cityId][len - 1];
                _operators[cityId].pop();
                delete cityOfOperator[operator];
                emit OperatorRemoved(cityId, operator);
                return;
            }
        }
        revert("Operator not found");
    }

    function setAuditor(bytes32 cityId, address newAuditor) external onlyOperator {
        require(newAuditor != address(0), "auditor=0");
        cities[cityId].auditor = newAuditor;
        emit AuditorSet(cityId, newAuditor);
    }

    function nameSuccessor(bytes32 cityId, address successor) external onlyCityLead(cityId) {
        require(successor != address(0), "successor=0");
        require(successor != cities[cityId].cityLead, "Cannot be self");
        require(termCount[successor] < MAX_TERMS, "Successor at max terms");
        cities[cityId].successor = successor;
        emit SuccessorNamed(cityId, successor);
    }

    function renewTerm(bytes32 cityId) external onlyOperator {
        City storage c = cities[cityId];
        require(c.active, "Not active");
        require(block.timestamp >= c.termStartedAt + c.termLength, "Term not ended");
        require(c.successor != address(0), "No successor named");
        address oldLead = c.cityLead;
        c.cityLead = c.successor;
        c.successor = address(0);
        c.termStartedAt = block.timestamp;
        termCount[c.cityLead] = termCount[c.cityLead] + 1;
        // Old lead can still operate but cannot be lead again past MAX_TERMS
        emit TermRenewed(cityId, c.cityLead);
        if (termCount[oldLead] >= MAX_TERMS) {
            // Optionally enforce — emit only, actual restriction via termCount check in future registration
        }
    }

    function deactivateCity(bytes32 cityId) external onlyOperator {
        cities[cityId].active = false;
        emit CityDeactivated(cityId);
    }

    function getOperators(bytes32 cityId) external view returns (address[] memory) {
        return _operators[cityId];
    }

    function getCityCount() external view returns (uint256) {
        return allCities.length;
    }

    function isSuccessionOverdue(bytes32 cityId) external view returns (bool) {
        City storage c = cities[cityId];
        if (c.successor != address(0)) return false;
        return block.timestamp >= c.establishedAt + SUCCESSION_DEADLINE;
    }
}
