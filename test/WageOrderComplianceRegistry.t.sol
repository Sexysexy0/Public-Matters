// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/WageOrderComplianceRegistry.sol";

contract MockPrivileges {
    mapping(address => bool) public operators;
    function setOperator(address a, bool v) external { operators[a] = v; }
    function isOperator(address a) external view returns (bool) { return operators[a]; }
}

contract WageOrderComplianceRegistryTest is Test {
    WageOrderComplianceRegistry registry;
    MockPrivileges mock;
    address operator = address(0xA11CE);
    address worker = address(0xB0B);

    function setUp() public {
        mock = new MockPrivileges();
        mock.setOperator(operator, true);
        registry = new WageOrderComplianceRegistry(address(mock));
    }

    function testRegisterWageOrder() public {
        vm.prank(operator);
        bytes32 orderId = registry.registerWageOrder("NCR", "NCR-28", 658, 718, uint64(block.timestamp));
        assertEq(registry.orderCount(), 1);
        (string memory region,,,,,,) = registry.wageOrders(orderId);
        assertEq(region, "NCR");
    }

    function testRegisterEmployer() public {
        vm.prank(operator);
        registry.registerEmployer(bytes32("emp1"), "ABC Agency", "NCR");
        (string memory name,,,,,,) = registry.employers(bytes32("emp1"));
        assertEq(name, "ABC Agency");
    }

    function testFileComplaint() public {
        vm.prank(operator);
        registry.registerEmployer(bytes32("emp1"), "ABC Agency", "NCR");

        vm.prank(worker);
        bytes32 complaintId = registry.fileComplaint(bytes32("emp1"), bytes32("evidence"), 1000);
        assertEq(registry.complaintCount(), 1);
        (,,, uint256 unpaidAmount,,) = registry.complaints(complaintId);
        assertEq(unpaidAmount, 1000);
    }

    function testResolveComplaintDoubleIndemnity() public {
        vm.prank(operator);
        registry.registerEmployer(bytes32("emp1"), "ABC Agency", "NCR");

        vm.prank(worker);
        bytes32 complaintId = registry.fileComplaint(bytes32("emp1"), bytes32("evidence"), 1000);

        vm.prank(operator);
        uint256 doubleIndemnity = registry.resolveComplaint(complaintId);
        assertEq(doubleIndemnity, 2000);
    }

    function testUnauthorizedCannotRegister() public {
        vm.prank(worker);
        vm.expectRevert(WageOrderComplianceRegistry.Unauthorized.selector);
        registry.registerEmployer(bytes32("emp1"), "ABC Agency", "NCR");
    }
}
