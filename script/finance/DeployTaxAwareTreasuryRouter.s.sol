// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script} from "forge-std/Script.sol";
import {TaxAwareTreasuryRouter} from "../../src/finance/TaxAwareTreasuryRouter.sol";

contract DeployTaxAwareTreasuryRouter is Script {
    function run() external returns (TaxAwareTreasuryRouter deployed) {
        uint256 deployerKey = vm.envUint("PRIVATE_KEY");
        address admin = vm.envOr("ADMIN_ADDRESS", vm.addr(deployerKey));
        address executor = vm.envOr("EXECUTOR_ADDRESS", admin);
        address taxVault = vm.envOr("TAX_RESERVE_VAULT", admin);
        address opsVault = vm.envOr("OPS_BUDGET_VAULT", admin);
        address treasury = vm.envOr("CORPORATE_TREASURY", admin);

        vm.startBroadcast(deployerKey);
        deployed = new TaxAwareTreasuryRouter(admin, executor, taxVault, opsVault, treasury);
        vm.stopBroadcast();
    }
}
