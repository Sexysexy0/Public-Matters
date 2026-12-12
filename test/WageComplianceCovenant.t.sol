// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/WageComplianceCovenant.sol";

contract WageComplianceCovenantTest is Test {
    WageComplianceCovenant internal covenant;
    address internal supplier = address(0xBEEF);

    function setUp() public {
        covenant = new WageComplianceCovenant();
    }

    function testCreateCovenant() public {
        bytes32 id = covenant.createCovenant("PE-2026-001", supplier, 120000, "National");
        WageComplianceCovenant.Covenant memory c = covenant.getCovenant(id);

        assertEq(c.supplier, supplier);
        assertEq(c.wageFloor, 120000);
        assertTrue(c.active);
    }

    function testSubmitAttestation() public {
        bytes32 id = covenant.createCovenant("PE-2026-001", supplier, 120000, "National");

        vm.prank(supplier);
        covenant.submitAttestation(id, keccak256("payroll-2026-01"));

        assertEq(covenant.attestationCount(id), 1);
    }

    function testOnlyAdminCanCreate() public {
        vm.prank(address(0x1234));
        vm.expectRevert("not admin");
        covenant.createCovenant("PE-2026-001", supplier, 120000, "National");
    }

    function testCannotCreateDuplicate() public {
        covenant.createCovenant("PE-2026-001", supplier, 120000, "National");

        vm.expectRevert("exists");
        covenant.createCovenant("PE-2026-001", supplier, 120000, "National");
    }

    function testVerifierCanAttest() public {
        bytes32 id = covenant.createCovenant("PE-2026-001", supplier, 120000, "National");
        address verifier = address(0xCAFE);

        covenant.setVerifier(verifier, true);

        vm.prank(verifier);
        covenant.submitAttestation(id, keccak256("audit-1"));

        assertEq(covenant.attestationCount(id), 1);
    }
}
