// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script} from "forge-std/Script.sol";
import {AuthenticityOracle} from "../src/AuthenticityOracle.sol";

contract DeployAuthenticityOracle is Script {
    function run() external returns (AuthenticityOracle oracle) {
        address opv = vm.envAddress("OPERATOR_PRIVILEGES_V2");
        vm.startBroadcast();
        oracle = new AuthenticityOracle(opv);
        vm.stopBroadcast();
    }
}
