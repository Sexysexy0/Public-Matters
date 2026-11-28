// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../src/TenureRewardRegistry.sol";

contract DeployTenureRewardRegistry is Script {
    function run() external returns (TenureRewardRegistry deployed) {
        uint256 pk = vm.envUint("PRIVATE_KEY");
        address privileges = vm.envAddress("PRIVILEGES_ADDRESS");

        vm.startBroadcast(pk);
        deployed = new TenureRewardRegistry(privileges);
        vm.stopBroadcast();
    }
}
