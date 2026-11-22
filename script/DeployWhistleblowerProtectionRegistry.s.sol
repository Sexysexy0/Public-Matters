// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../contracts/WhistleblowerProtectionRegistry.sol";

contract DeployWhistleblowerProtectionRegistry is Script {
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        bytes32 merkleRoot = vm.envBytes32("MERKLE_ROOT");

        vm.startBroadcast(deployerPrivateKey);
        WhistleblowerProtectionRegistry registry = new WhistleblowerProtectionRegistry(merkleRoot);
        vm.stopBroadcast();

        console.log("WhistleblowerProtectionRegistry deployed at:", address(registry));
    }
}
