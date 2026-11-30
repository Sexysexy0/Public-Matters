// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../src/archive/sketches/EvidenceRegistry.sol";

contract DeployEvidenceRegistry is Script {
    function run() external {
        vm.startBroadcast();
        new EvidenceRegistry();
        vm.stopBroadcast();
    }
}
