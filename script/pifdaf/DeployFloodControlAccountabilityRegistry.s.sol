// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "forge-std/console2.sol";

import "../../src/pifdaf/modules/FloodControlAccountabilityRegistry.sol";
import "../../src/pifdaf/interfaces/IPIFDAFOperatorPrivileges.sol";

contract DeployFloodControlAccountabilityRegistry is Script {
    function run()
        external
        returns (FloodControlAccountabilityRegistry deployed)
    {
        uint256 pk = vm.envUint("PRIVATE_KEY");
        address expectedDeployer = vm.envAddress("WALLET_ADDRESS");
        address privileges = vm.envAddress("OPERATOR_PRIVILEGES_V2_ADDRESS");
        address procurement = vm.envAddress("PROCUREMENT_REGISTRY_ADDRESS");
        address deployer = vm.addr(pk);

        require(deployer == expectedDeployer, "PRIVATE_KEY mismatch");
        require(privileges.code.length > 0, "Privileges contract missing");
        require(procurement.code.length > 0, "Procurement contract missing");
        require(
            IPIFDAFOperatorPrivileges(privileges).isOperator(deployer),
            "Deployer is not an operator"
        );

        console2.log("Deployer:", deployer);
        console2.log("OperatorPrivilegesV2:", privileges);
        console2.log("ProcurementTransparencyRegistry:", procurement);

        vm.startBroadcast(pk);
        deployed = new FloodControlAccountabilityRegistry(
            privileges,
            procurement
        );
        vm.stopBroadcast();

        console2.log("Flood Control deployed:", address(deployed));
    }
}
