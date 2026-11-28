// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "../src/BakerySupplySettlementRegistry.sol";

interface VmDeploy {
    function envAddress(string calldata) external returns (address);
    function startBroadcast() external;
    function stopBroadcast() external;
}

contract DeployBakerySupplySettlementRegistry {
    VmDeploy constant vm = VmDeploy(address(uint160(uint256(keccak256("hevm cheat code")))));

    function run() external returns (BakerySupplySettlementRegistry deployed) {
        address privileges = vm.envAddress("OPERATOR_PRIVILEGES_V2");
        vm.startBroadcast();
        deployed = new BakerySupplySettlementRegistry(privileges);
        vm.stopBroadcast();
    }
}
