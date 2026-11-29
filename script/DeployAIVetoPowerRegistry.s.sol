// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script} from "forge-std/Script.sol";
import {AIVetoPowerRegistry} from "../src/AIVetoPowerRegistry.sol";

contract DeployAIVetoPowerRegistry is Script {
    function run() external returns (AIVetoPowerRegistry registry) {
        address opv = vm.envAddress("OPERATOR_PRIVILEGES_V2");
        vm.startBroadcast();
        registry = new AIVetoPowerRegistry(opv);
        vm.stopBroadcast();
    }
}
