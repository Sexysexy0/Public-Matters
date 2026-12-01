// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/MarketAccountability.sol";

contract MarketAccountabilityTest is Test {
    MarketAccountability market;
    address attacker = address(0xBAD);
    address dept = address(0x1234);

    function setUp() public {
        market = new MarketAccountability();
    }

    function testOnlyOwnerCanSetScore() public {
        vm.prank(attacker);
        vm.expectRevert();
        market.setPerformanceScore(dept, 100);
    }

    function testOwnerCanSetScore() public {
        market.setPerformanceScore(dept, 80);
        assertEq(market.performanceScores(dept), 80);
    }

    function testRejectScoreAbove100() public {
        vm.expectRevert("Score above 100");
        market.setPerformanceScore(dept, 101);
    }
}
