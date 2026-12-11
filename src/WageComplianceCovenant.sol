// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract WageComplianceCovenant {
    struct Covenant {
        string contractRef;
        address supplier;
        uint256 wageFloor;
        string coverage;
        bytes32 latestAttestation;
        bool active;
        uint256 createdAt;
    }

    address public admin;
    mapping(address => bool) public verifiers;
    mapping(bytes32 => Covenant) private _covenants;
    mapping(bytes32 => bytes32[]) private _attestations;

    event CovenantCreated(
        bytes32 indexed id, string contractRef, address indexed supplier, uint256 wageFloor, string coverage
    );
    event AttestationSubmitted(bytes32 indexed id, bytes32 attestationHash, address indexed submittedBy);
    event CovenantStatusChanged(bytes32 indexed id, bool active);
    event VerifierUpdated(address indexed verifier, bool allowed);

    modifier onlyAdmin() {
        require(msg.sender == admin, "not admin");
        _;
    }

    constructor() {
        admin = msg.sender;
    }

    function setVerifier(address verifier, bool allowed) external onlyAdmin {
        verifiers[verifier] = allowed;
        emit VerifierUpdated(verifier, allowed);
    }

    function createCovenant(string calldata contractRef, address supplier, uint256 wageFloor, string calldata coverage)
        external
        onlyAdmin
        returns (bytes32 id)
    {
        require(supplier != address(0), "zero supplier");
        require(wageFloor > 0, "zero wage");

        id = keccak256(abi.encodePacked(contractRef, supplier));
        require(!_covenants[id].active, "exists");

        _covenants[id] = Covenant({
            contractRef: contractRef,
            supplier: supplier,
            wageFloor: wageFloor,
            coverage: coverage,
            latestAttestation: bytes32(0),
            active: true,
            createdAt: block.timestamp
        });

        emit CovenantCreated(id, contractRef, supplier, wageFloor, coverage);
    }

    function submitAttestation(bytes32 id, bytes32 attestationHash) external {
        Covenant storage c = _covenants[id];
        require(c.active, "inactive");
        require(msg.sender == c.supplier || verifiers[msg.sender] || msg.sender == admin, "not allowed");
        require(attestationHash != bytes32(0), "empty hash");

        c.latestAttestation = attestationHash;
        _attestations[id].push(attestationHash);

        emit AttestationSubmitted(id, attestationHash, msg.sender);
    }

    function setActive(bytes32 id, bool active) external onlyAdmin {
        require(_covenants[id].createdAt != 0, "missing");
        _covenants[id].active = active;
        emit CovenantStatusChanged(id, active);
    }

    function getCovenant(bytes32 id) external view returns (Covenant memory) {
        return _covenants[id];
    }

    function attestationCount(bytes32 id) external view returns (uint256) {
        return _attestations[id].length;
    }

    function getAttestation(bytes32 id, uint256 index) external view returns (bytes32) {
        return _attestations[id][index];
    }
}
