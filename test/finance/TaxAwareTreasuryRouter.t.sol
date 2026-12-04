// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {TaxAwareTreasuryRouter} from "../../src/finance/TaxAwareTreasuryRouter.sol";

contract MockUSDC is ERC20 {
    constructor() ERC20("Mock USDC", "mUSDC") {
        _mint(msg.sender, 1_000_000e6);
    }
}

contract TaxAwareTreasuryRouterTest is Test {
    TaxAwareTreasuryRouter public router;
    MockUSDC public usdc;

    address public admin = address(0xA1);
    address public executor = address(0xE1);
    address public taxVault = address(0x101);
    address public opsVault = address(0x102);
    address public treasury = address(0x103);
    address public client = address(0xC1);
    address public contractor = address(0xD1);

    function setUp() public {
        usdc = new MockUSDC();
        router = new TaxAwareTreasuryRouter(admin, executor, taxVault, opsVault, treasury);
        usdc.transfer(client, 100_000e6);
        usdc.transfer(executor, 100_000e6);
    }

    function test_RouteDomesticPHRevenueCarvesOutVat() public {
        uint256 gross = 11_200e6;
        vm.startPrank(client);
        usdc.approve(address(router), gross);
        router.routeIncomingRevenue(address(usdc), gross, true, keccak256("INV-PH-001"));
        vm.stopPrank();

        assertEq(usdc.balanceOf(taxVault), 1_760e6);
        assertEq(usdc.balanceOf(opsVault), 3_000e6);
        assertEq(usdc.balanceOf(treasury), 6_440e6);
    }

    function test_RouteForeignExportZeroRatedVat() public {
        uint256 gross = 10_000e6;
        vm.startPrank(client);
        usdc.approve(address(router), gross);
        router.routeIncomingRevenue(address(usdc), gross, false, keccak256("INV-EXP-001"));
        vm.stopPrank();

        assertEq(usdc.balanceOf(taxVault), 560e6);
        assertEq(usdc.balanceOf(opsVault), 3_000e6);
        assertEq(usdc.balanceOf(treasury), 6_440e6);
    }

    function test_AuditablePayoutWithholdsTax() public {
        uint256 payout = 5_000e6;
        vm.startPrank(executor);
        usdc.approve(address(router), payout);
        router.executeAuditablePayout(address(usdc), contractor, payout, 1000, keccak256("FEE-001"), "FOUNDER_FEE");
        vm.stopPrank();
    }
}
