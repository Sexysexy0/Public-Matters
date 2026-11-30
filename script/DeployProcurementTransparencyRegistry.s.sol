// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../src/sectors/civic-lgu/ProcurementTransparencyRegistry.sol";

contract DeployProcurementTransparencyRegistry is Script {
    function run() external returns (ProcurementTransparencyRegistry deployed) {
        uint256 pk = vm.envUint("PRIVATE_KEY");
        address privileges = vm.envAddress("PRIVILEGES_ADDRESS");

        vm.startBroadcast(pk);
        deployed = new ProcurementTransparencyRegistry(privileges);
        vm.stopBroadcast();
    }
}
