// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {MSMERescueProtocol} from "../../../src/sectors/msme/MSMERescueProtocol.sol";

contract MockPesoStable is ERC20 {
    constructor() ERC20("Mock PHP Stable", "mPHP") {
        _mint(msg.sender, 1_000_000e6);
    }
}

contract MSMERescueProtocolTest is Test {
    MSMERescueProtocol public rescue;
    MockPesoStable public php;

    address public admin = address(0xA1);
    address public coordinator = address(0xC1);
    address public supplier = address(0x51);
    address public shopA = address(0x11);
    address public shopB = address(0x12);
    address public cogsVault = address(0x21);
    address public opexVault = address(0x22);
    address public profitVault = address(0x23);
    address public suki = address(0x31);

    function setUp() public {
        php = new MockPesoStable();
        rescue = new MSMERescueProtocol(admin, coordinator);

        php.transfer(shopA, 50_000e6);
        php.transfer(shopB, 50_000e6);
        php.transfer(suki, 10_000e6);
    }

    function test_CooperativeBulkSupplyPool() public {
        vm.prank(coordinator);
        uint256 poolId = rescue.createBulkPool("Wholesale Burger Patties & Buns", address(php), supplier, 20_000e6, 7 days);

        vm.startPrank(shopA);
        php.approve(address(rescue), 12_000e6);
        rescue.commitToBulkPool(poolId, 12_000e6);
        vm.stopPrank();

        vm.startPrank(shopB);
        php.approve(address(rescue), 8_000e6);
        rescue.commitToBulkPool(poolId, 8_000e6);
        vm.stopPrank();

        vm.prank(coordinator);
        rescue.settleBulkPool(poolId);

        assertEq(php.balanceOf(supplier), 20_000e6);
    }

    function test_ZeroCommissionSaleAndCogsOpexGuard() public {
        vm.prank(shopA);
        rescue.registerMerchant("JackO Local Burger Hub", cogsVault, opexVault, profitVault, 4500, 3000, 500);

        vm.startPrank(suki);
        php.approve(address(rescue), 1_000e6);
        rescue.processDirectSukiOrder(shopA, address(php), 1_000e6, 0);
        vm.stopPrank();

        // 1,000 mPHP -> 450 COGS (ingredients), 300 OpEx (rent/utilities), 250 Net Profit, 50 Suki Credits
        assertEq(php.balanceOf(cogsVault), 450e6);
        assertEq(php.balanceOf(opexVault), 300e6);
        assertEq(php.balanceOf(profitVault), 250e6);
        assertEq(rescue.sukiCredits(suki), 50e6);
    }
}
