// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;
import "forge-std/Test.sol";
import "../src/OperatorPrivileges.sol";
import "../contracts/AnonymousBallotShield.sol";

contract AnonymousBallotShieldTest is Test {
    OperatorPrivileges privileges;
    AnonymousBallotShield ballot;
    
    address op = vm.addr(1);
    address voter1 = vm.addr(2);
    address voter2 = vm.addr(3);

    function setUp() public {
        privileges = new OperatorPrivileges();
        privileges.addOperator(op);
        ballot = new AnonymousBallotShield(address(privileges));
    }

    function testFullCommitRevealCycle() public {
        vm.prank(op);
        ballot.createBallot("Approve Budget?", 1 days, 1 days);

        // FIX: 6 elements lang ang struct. 5 commas.
        (, , uint256 revealDeadline, , , ) = ballot.ballots(0);
        
        console.log("Initial time:", block.timestamp);
        console.log("Reveal deadline:", revealDeadline);

        bytes32 salt1 = keccak256("secret1");
        bytes32 commitment1 = keccak256(abi.encodePacked(true, salt1));
        bytes32 salt2 = keccak256("secret2");
        bytes32 commitment2 = keccak256(abi.encodePacked(false, salt2));

        vm.prank(voter1);
        ballot.commitVote(0, commitment1);
        vm.prank(voter2);
        ballot.commitVote(0, commitment2);

        // Fast forward past commit deadline
        vm.warp(block.timestamp + 1 days + 1);
        console.log("After commit warp:", block.timestamp);

        vm.prank(voter1);
        ballot.revealVote(0, true, salt1);
        vm.prank(voter2);
        ballot.revealVote(0, false, salt2);

        // Fast forward past reveal deadline
        vm.warp(revealDeadline + 1);
        console.log("After reveal warp:", block.timestamp);

        vm.prank(op);
        ballot.closeBallot(0);

        (, , , , , AnonymousBallotShield.BallotStatus status) = ballot.ballots(0);
        assertEq(uint(status), uint(uint(AnonymousBallotShield.BallotStatus.Closed)));
    }
}
