// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../src/archive/sketches/AccountabilityArc.sol";

contract DeployAccountabilityArc is Script {
    function run() external {
        vm.startBroadcast();
        new AccountabilityArc();
        vm.stopBroadcast();
    }
}
