// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import "forge-std/Test.sol";
import "../src/OperatorPrivileges.sol";
import "../src/MeritocraticHiringRegistry.sol";

contract MeritocraticHiringRegistryTest is Test {
    OperatorPrivileges privileges;
    MeritocraticHiringRegistry hiring;

    address university = vm.addr(1);
    address employer = vm.addr(2);
    address cumLaudeGrad = vm.addr(3);
    address backerGrad = vm.addr(4); // Has a backer but no credentials

    bytes32 constant CRIM_DEGREE = keccak256("BS-Criminology-BULSU");
    bytes32 constant JOB_ID = keccak256("PNP-Officer-01");

    function setUp() public {
        privileges = new OperatorPrivileges();
        privileges.addOperator(university);
        privileges.addOperator(employer);
        hiring = new MeritocraticHiringRegistry(address(privileges));
    }

    function testMeritocraticHiring() public {
        // 1. University verifies the Cum Laude grad
        vm.prank(university);
        hiring.verifyCandidate(cumLaudeGrad, CRIM_DEGREE, 90); // 90 is board rating

        // 2. Employer posts job requiring Criminology degree and 80+ rating
        vm.prank(employer);
        hiring.postJob(JOB_ID, CRIM_DEGREE, 80);

        // 3. Grad applies. Awtomatikong pumasa.
        vm.prank(cumLaudeGrad);
        hiring.applyForJob(JOB_ID);

        address[] memory applicants = hiring.getQualifiedApplicants(JOB_ID);
        assertEq(applicants.length, 1);
        assertEq(applicants[0], cumLaudeGrad);
    }

    function testBackerCannotBypassQualifications() public {
        // 1. Employer posts job
        vm.prank(employer);
        hiring.postJob(JOB_ID, CRIM_DEGREE, 80);

        // 2. The "Backer" grad tries to apply without verified credentials
        vm.prank(backerGrad);
        vm.expectRevert("Candidate not verified");
        hiring.applyForJob(JOB_ID);
    }
}
