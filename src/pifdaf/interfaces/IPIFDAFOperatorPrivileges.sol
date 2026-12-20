// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @notice Shared read-only operator interface compatible with
/// OperatorPrivileges and OperatorPrivilegesV2.
interface IPIFDAFOperatorPrivileges {
    function isOperator(address account) external view returns (bool);
}
