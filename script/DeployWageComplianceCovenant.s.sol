// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../src/WageComplianceCovenant.sol";

contract DeployWageComplianceCovenant is Script {
    function run() external returns (WageComplianceCovenant covenant) {
        uint256 privateKey = vm.envUint("PRIVATE_KEY");

        vm.startBroadcast(privateKey);
        covenant = new WageComplianceCovenant();
        vm.stopBroadcast();
    }
}
