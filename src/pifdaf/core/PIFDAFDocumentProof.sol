// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title PIFDAFDocumentProof
/// @notice Utilities for hashing and verifying document bytes.
/// @dev Store document bytes off-chain. Publish the resulting hash on-chain.
library PIFDAFDocumentProof {
    error HashMismatch();

    function hashDocument(bytes memory document)
        internal
        pure
        returns (bytes32)
    {
        return keccak256(document);
    }

    function verifyDocument(
        bytes memory document,
        bytes32 expectedHash
    ) internal pure returns (bool) {
        if (keccak256(document) != expectedHash) {
            revert HashMismatch();
        }

        return true;
    }
}
