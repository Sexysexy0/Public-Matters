// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/TenureRewardRegistry.sol";

contract MockPrivileges {
    mapping(address => bool) public operators;
    function setOperator(address a, bool v) external { operators[a] = v; }
    function isOperator(address a) external view returns (bool) { return operators[a]; }
}

contract TenureRewardRegistryTest is Test {
    TenureRewardRegistry registry;
    MockPrivileges mock;
    address operator = address(0xA11CE);
    bytes32 empId = keccak256("emp-001");
    bytes32 employerId = keccak256("abc-agency");

    function setUp() public {
        mock = new MockPrivileges();
        mock.setOperator(operator, true);
        registry = new TenureRewardRegistry(address(mock));
    }

    function testRegisterEmployee() public {
        vm.prank(operator);
        registry.registerEmployee(empId, employerId, 718, uint64(block.timestamp));
        assertEq(registry.employeeCount(), 1);
        (bytes32 eid,,,,,, bool active) = registry.employees(empId);
        assertEq(eid, employerId);
        assertTrue(active);
    }

    function testRegularizeEmployee() public {
        vm.prank(operator);
        registry.registerEmployee(empId, employerId, 718, uint64(block.timestamp));
        vm.prank(operator);
        registry.regularizeEmployee(empId);
        (, uint256 headcount, uint256 regularCount) = registry.getEmployerScore(employerId);
        assertEq(regularCount, 1);
        assertEq(headcount, 1);
    }

    function testTierPercent() public {
        assertEq(registry.tierPercent(0), 0);
        assertEq(registry.tierPercent(1), 2);
        assertEq(registry.tierPercent(3), 5);
        assertEq(registry.tierPercent(5), 8);
        assertEq(registry.tierPercent(10), 12);
        assertEq(registry.tierPercent(15), 15);
    }

    function testClaimBonusAfterFiveYears() public {
        vm.prank(operator);
        registry.registerEmployee(empId, employerId, 718, uint64(block.timestamp));
        vm.warp(block.timestamp + 5 * 365 days);
        vm.prank(operator);
        uint256 bonus = registry.claimAnnualBonus(empId);
        assertEq(bonus, 20965);
    }

    function testCannotClaimTwiceSameYear() public {
        vm.prank(operator);
        registry.registerEmployee(empId, employerId, 718, uint64(block.timestamp));
        vm.warp(block.timestamp + 5 * 365 days);
        vm.prank(operator);
        registry.claimAnnualBonus(empId);
        vm.prank(operator);
        vm.expectRevert(TenureRewardRegistry.NoBonusDue.selector);
        registry.claimAnnualBonus(empId);
    }

    function testUnauthorizedCannotRegister() public {
        vm.prank(address(0xB0B));
        vm.expectRevert(TenureRewardRegistry.Unauthorized.selector);
        registry.registerEmployee(empId, employerId, 718, uint64(block.timestamp));
    }
}
