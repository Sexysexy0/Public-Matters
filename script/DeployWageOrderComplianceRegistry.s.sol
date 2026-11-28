// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "../src/WageOrderComplianceRegistry.sol";

interface VmDeploy {
    function envAddress(string calldata) external returns (address);
    function startBroadcast() external;
    function stopBroadcast() external;
}

contract DeployWageOrderComplianceRegistry {
    VmDeploy constant vm = VmDeploy(address(uint160(uint256(keccak256("hevm cheat code")))));

    function run() external returns (WageOrderComplianceRegistry deployed) {
        address privileges = vm.envAddress("OPERATOR_PRIVILEGES_V2");
        vm.startBroadcast();
        deployed = new WageOrderComplianceRegistry(privileges);
        vm.stopBroadcast();
    }
}
