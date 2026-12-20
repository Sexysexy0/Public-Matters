// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "forge-std/console2.sol";

import "../../src/pifdaf/modules/PoliticalDynastyAccountabilityRegistry.sol";
import "../../src/pifdaf/interfaces/IPIFDAFOperatorPrivileges.sol";

contract DeployPoliticalDynastyAccountabilityRegistry is Script {
    function run()
        external
        returns (PoliticalDynastyAccountabilityRegistry deployed)
    {
        uint256 pk = vm.envUint("PRIVATE_KEY");
        address expectedDeployer = vm.envAddress("WALLET_ADDRESS");
        address privileges = vm.envAddress("OPERATOR_PRIVILEGES_V2_ADDRESS");
        address deployer = vm.addr(pk);

        require(deployer == expectedDeployer, "PRIVATE_KEY mismatch");
        require(privileges.code.length > 0, "Privileges contract missing");
        require(
            IPIFDAFOperatorPrivileges(privileges).isOperator(deployer),
            "Deployer is not an operator"
        );

        console2.log("Deployer:", deployer);
        console2.log("OperatorPrivilegesV2:", privileges);

        vm.startBroadcast(pk);
        deployed = new PoliticalDynastyAccountabilityRegistry(privileges);
        vm.stopBroadcast();

        console2.log("PDPAR deployed:", address(deployed));
    }
}
