// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/utils/cryptography/MerkleProof.sol";

contract WhistleblowerProtectionRegistry {
    address public owner;
    bytes32 public merkleRoot;
    mapping(bytes32 => bool) public usedNullifiers;

    event ReportSubmitted(bytes32 indexed nullifier, bytes32 evidenceHash, uint256 timestamp);

    constructor(bytes32 _merkleRoot) {
        owner = msg.sender;
        merkleRoot = _merkleRoot;
    }

    modifier onlyOwner() {
        require(msg.sender == owner, "Not owner");
        _;
    }

    function submitReport(
        bytes32[] calldata proof,
        bytes32 nullifier,
        bytes32 evidenceHash
    ) external {
        require(!usedNullifiers[nullifier], "Nullifier already used");
        bytes32 leaf = keccak256(abi.encodePacked(msg.sender));
        require(MerkleProof.verify(proof, merkleRoot, leaf), "Invalid proof");
        usedNullifiers[nullifier] = true;
        emit ReportSubmitted(nullifier, evidenceHash, block.timestamp);
    }

    function updateMerkleRoot(bytes32 _newRoot) external onlyOwner {
        merkleRoot = _newRoot;
    }
}
