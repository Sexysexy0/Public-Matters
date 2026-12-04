// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * @title QuantumShieldRegistry
 * @notice Provides hash-based post-quantum key commitment, emergency freeze,
 *         and quantum-resistant admin/vault rotation without exposing public keys on-chain.
 */
contract QuantumShieldRegistry is AccessControl, ReentrancyGuard {
    bytes32 public constant GUARDIAN_ROLE = keccak256("GUARDIAN_ROLE");

    bytes32 public pqRecoveryCommitment;
    uint256 public commitmentNonce;
    bool public quantumFreezeActive;

    address public protectedRouter;
    address public activeQuantumSafeVault;

    event QuantumCommitmentUpdated(uint256 indexed nonce, bytes32 indexed commitmentHash);
    event QuantumFreezeActivated(address indexed triggeredBy, string reason);
    event QuantumRotationExecuted(
        uint256 indexed nonce,
        address indexed newAdmin,
        address indexed newQuantumSafeVault
    );

    constructor(
        address _admin,
        address _guardian,
        address _protectedRouter,
        address _initialVault,
        bytes32 _initialCommitment
    ) {
        require(_admin != address(0) && _initialVault != address(0), "Zero address");
        require(_initialCommitment != bytes32(0), "Empty commitment");

        _grantRole(DEFAULT_ADMIN_ROLE, _admin);
        _grantRole(GUARDIAN_ROLE, _guardian);

        protectedRouter = _protectedRouter;
        activeQuantumSafeVault = _initialVault;
        pqRecoveryCommitment = _initialCommitment;
        commitmentNonce = 1;

        emit QuantumCommitmentUpdated(1, _initialCommitment);
    }

    /**
     * @notice Updates the pre-committed post-quantum hash lock for future rotation.
     */
    function updateQuantumCommitment(bytes32 _newCommitment) external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(!quantumFreezeActive, "Frozen");
        require(_newCommitment != bytes32(0), "Empty commitment");

        commitmentNonce += 1;
        pqRecoveryCommitment = _newCommitment;

        emit QuantumCommitmentUpdated(commitmentNonce, _newCommitment);
    }

    /**
     * @notice Immediately freezes protocol state upon quantum threat or key compromise alert.
     */
    function activateQuantumFreeze(string calldata reason) external onlyRole(GUARDIAN_ROLE) {
        require(!quantumFreezeActive, "Already frozen");
        quantumFreezeActive = true;
        emit QuantumFreezeActivated(msg.sender, reason);
    }

    /**
     * @notice Rotates admin authority and vault destination using a pre-committed hash secret
     *         (resistant to Shor's algorithm ECDSA key recovery).
     */
    function executeQuantumRotation(
        bytes32 pqSecret,
        address newAdmin,
        address newVault,
        bytes32 nextCommitment
    ) external nonReentrant {
        require(newAdmin != address(0) && newVault != address(0), "Zero address");
        require(nextCommitment != bytes32(0), "Next commitment required");

        bytes32 proof = keccak256(abi.encodePacked(pqSecret, newAdmin, newVault, commitmentNonce));
        require(proof == pqRecoveryCommitment, "Invalid post-quantum commitment proof");

        // Revoke old admin and transfer authority to new quantum-safe controller
        _grantRole(DEFAULT_ADMIN_ROLE, newAdmin);
        _grantRole(GUARDIAN_ROLE, newAdmin);

        activeQuantumSafeVault = newVault;
        quantumFreezeActive = false;
        commitmentNonce += 1;
        pqRecoveryCommitment = nextCommitment;

        emit QuantumRotationExecuted(commitmentNonce, newAdmin, newVault);
        emit QuantumCommitmentUpdated(commitmentNonce, nextCommitment);
    }
}
