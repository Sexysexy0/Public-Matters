// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {CityCellRegistry} from "../src/sectors/civic-lgu/CityCellRegistry.sol";

contract MockOperatorPrivileges {
    mapping(address => bool) public ops;

    function setOperator(address a, bool v) external {
        ops[a] = v;
    }

    function isOperator(address a) external view returns (bool) {
        return ops[a];
    }
}

contract CityCellRegistryTest is Test {
    MockOperatorPrivileges privileges;
    CityCellRegistry registry;

    address op = vm.addr(1);
    address lead = vm.addr(2);
    address op1 = vm.addr(3);
    address op2 = vm.addr(4);
    address auditor = vm.addr(5);
    address successor = vm.addr(6);

    bytes32 constant CITY_ID = keccak256("pasig");

    function setUp() public {
        privileges = new MockOperatorPrivileges();
        privileges.setOperator(op, true);
        registry = new CityCellRegistry(address(privileges));
    }

    function _operators() internal view returns (address[] memory arr) {
        arr = new address[](2);
        arr[0] = op1;
        arr[1] = op2;
    }

    function testRegisterCity() public {
        vm.prank(op);
        registry.registerCity(
            CITY_ID, "Pasig", lead, _operators(), auditor, 365 days, bytes32("pool1"), bytes32("escrow1")
        );
        (bytes32 id, string memory name, address l,,,,,, bool active,,) = registry.cities(CITY_ID);
        assertEq(id, CITY_ID);
        assertEq(name, "Pasig");
        assertEq(l, lead);
        assertTrue(active);
        assertEq(registry.getCityCount(), 1);
        assertEq(registry.termCount(lead), 1);
    }

    function testCannotRegisterDuplicateCity() public {
        vm.startPrank(op);
        registry.registerCity(CITY_ID, "Pasig", lead, _operators(), auditor, 365 days, 0, 0);
        vm.expectRevert("City exists");
        registry.registerCity(CITY_ID, "Pasig2", lead, _operators(), auditor, 365 days, 0, 0);
        vm.stopPrank();
    }

    function testCannotRegisterWithoutOperators() public {
        address[] memory arr = new address[](1);
        arr[0] = op1;
        vm.prank(op);
        vm.expectRevert("Need 2+ operators");
        registry.registerCity(CITY_ID, "Pasig", lead, arr, auditor, 365 days, 0, 0);
    }

    function testNonOperatorCannotRegister() public {
        vm.prank(lead);
        vm.expectRevert("Not authorized operator");
        registry.registerCity(CITY_ID, "Pasig", lead, _operators(), auditor, 365 days, 0, 0);
    }

    function testAddOperator() public {
        vm.prank(op);
        registry.registerCity(CITY_ID, "Pasig", lead, _operators(), auditor, 365 days, 0, 0);
        address newOp = vm.addr(10);
        vm.prank(lead);
        registry.addOperator(CITY_ID, newOp);
        assertEq(registry.getOperators(CITY_ID).length, 3);
        assertEq(registry.cityOfOperator(newOp), CITY_ID);
    }

    function testNameSuccessorAndRenew() public {
        vm.prank(op);
        registry.registerCity(CITY_ID, "Pasig", lead, _operators(), auditor, 365 days, 0, 0);
        vm.prank(lead);
        registry.nameSuccessor(CITY_ID, successor);
        vm.warp(block.timestamp + 366 days);
        vm.prank(op);
        registry.renewTerm(CITY_ID);
        (,, address newLead,,,,,,,,) = registry.cities(CITY_ID);
        assertEq(newLead, successor);
        assertEq(registry.termCount(successor), 1);
    }

    function testSuccessionOverdue() public {
        vm.prank(op);
        registry.registerCity(CITY_ID, "Pasig", lead, _operators(), auditor, 365 days, 0, 0);
        assertFalse(registry.isSuccessionOverdue(CITY_ID));
        vm.warp(block.timestamp + 181 days);
        assertTrue(registry.isSuccessionOverdue(CITY_ID));
    }

    function testDeactivate() public {
        vm.startPrank(op);
        registry.registerCity(CITY_ID, "Pasig", lead, _operators(), auditor, 365 days, 0, 0);
        registry.deactivateCity(CITY_ID);
        vm.stopPrank();
        (,,,,,,,, bool active,,) = registry.cities(CITY_ID);
        assertFalse(active);
    }
}
