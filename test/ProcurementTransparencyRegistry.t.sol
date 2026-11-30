// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/sectors/civic-lgu/ProcurementTransparencyRegistry.sol";

contract MockPrivileges {
    mapping(address => bool) public operators;
    function setOperator(address a, bool v) external { operators[a] = v; }
    function isOperator(address a) external view returns (bool) { return operators[a]; }
}

contract ProcurementTransparencyRegistryTest is Test {
    ProcurementTransparencyRegistry registry;
    MockPrivileges mock;
    address operator = address(0xA11CE);
    bytes32 contractorId = keccak256("contractor-001");
    bytes32 projectId = keccak256("project-001");

    function setUp() public {
        mock = new MockPrivileges();
        mock.setOperator(operator, true);
        registry = new ProcurementTransparencyRegistry(address(mock));
    }

    function _registerContractor() internal {
        vm.prank(operator);
        registry.registerContractor(contractorId, "ABC Construction", "SEC-12345", true);
    }

    function _registerProject() internal {
        _registerContractor();
        vm.prank(operator);
        registry.registerProject(projectId, contractorId, "DPWH", "Flood control dike", "Marikina", 100_000_000, uint64(block.timestamp));
    }

    function testRegisterContractor() public {
        _registerContractor();
        assertEq(registry.contractorCount(), 1);
        (string memory name,, bool verified,,) = registry.contractors(contractorId);
        assertEq(name, "ABC Construction");
        assertTrue(verified);
    }

    function testRegisterProject() public {
        _registerProject();
        assertEq(registry.projectCount(), 1);
        assertEq(registry.totalBudget(), 100_000_000);
    }

    function testRecordDisbursement() public {
        _registerProject();
        vm.prank(operator);
        registry.recordDisbursement(projectId, 40_000_000);
        (,,,,, uint256 disbursed,,,,) = registry.projects(projectId);
        assertEq(disbursed, 40_000_000);
    }

    function testCannotOverBudget() public {
        _registerProject();
        vm.prank(operator);
        vm.expectRevert(ProcurementTransparencyRegistry.OverBudget.selector);
        registry.recordDisbursement(projectId, 150_000_000);
    }

    function testCompleteWithoutEvidenceFlagsProject() public {
        _registerProject();
        vm.prank(operator);
        registry.completeProject(projectId, false);
        assertTrue(registry.ghostProjectRisk(projectId));
    }

    function testCompleteWithEvidenceIsClean() public {
        _registerProject();
        vm.prank(operator);
        registry.completeProject(projectId, true);
        assertFalse(registry.ghostProjectRisk(projectId));
    }

    function testContractorConcentration() public {
        _registerProject();
        assertEq(registry.contractorConcentration(contractorId), 10000);
    }

    function testUnauthorizedCannotRegister() public {
        vm.prank(address(0xB0B));
        vm.expectRevert(ProcurementTransparencyRegistry.Unauthorized.selector);
        registry.registerContractor(contractorId, "ABC Construction", "SEC-12345", true);
    }
}
