// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../src/WaterwayOperatorRegistry.sol";

contract DeployWaterwayOperatorRegistry is Script {
    function run() external {
        address privileges = 0x1ec4a1fB4e8D297DE39b3995Bcbbd8c5e7fcEF98;
        vm.startBroadcast();
        WaterwayOperatorRegistry reg = new WaterwayOperatorRegistry(privileges);
        vm.stopBroadcast();
        console.log("WaterwayOperatorRegistry:", address(reg));
    }
}
