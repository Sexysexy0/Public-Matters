// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script} from "forge-std/Script.sol";
import {CityCellRegistry} from "../src/sectors/civic-lgu/CityCellRegistry.sol";

contract DeployCityCellRegistry is Script {
    function run() external returns (CityCellRegistry registry) {
        address opv = vm.envAddress("OPERATOR_PRIVILEGES_V2");
        vm.startBroadcast();
        registry = new CityCellRegistry(opv);
        vm.stopBroadcast();
    }
}
