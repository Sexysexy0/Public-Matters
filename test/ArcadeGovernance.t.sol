// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/ArcadeGovernance.sol";

contract ArcadeGovernanceTest is Test {
    ArcadeGovernance public arcade;

    address voter2 = address(0x2);
    address voter3 = address(0x3);
    address attacker = address(0xBAD);

    function setUp() public {
        arcade = new ArcadeGovernance();
        arcade.addMember(voter2);
        arcade.addMember(voter3);
    }

    function testCreateAndVoteProposal() public {
        arcade.createProposal("Build the Wall Arcade");
        arcade.vote(0, true);

        vm.prank(voter2);
        arcade.vote(0, true);

        (,, uint256 votesFor, uint256 votesAgainst,) = arcade.proposals(0);
        assertEq(votesFor, 2, "Should have 2 votes for");
        assertEq(votesAgainst, 0, "Should have 0 votes against");
    }

    function testCannotVoteTwice() public {
        arcade.createProposal("No Double Voting");
        arcade.vote(0, true);

        vm.expectRevert("Already voted");
        arcade.vote(0, true);
    }

    function testExecuteProposal() public {
        arcade.createProposal("Execute This");

        arcade.vote(0, true);

        vm.prank(voter2);
        arcade.vote(0, false);

        vm.prank(voter3);
        arcade.vote(0, true);

        arcade.execute(0);

        (,,,, bool executed) = arcade.proposals(0);
        assertTrue(executed, "Should be executed");
    }

    function testNonMemberCannotVote() public {
        arcade.createProposal("Members Only");

        vm.prank(attacker);
        vm.expectRevert("Not a member");
        arcade.vote(0, true);
    }

    function testNonMemberCannotCreateProposal() public {
        vm.prank(attacker);
        vm.expectRevert("Not a member");
        arcade.createProposal("Unauthorized");
    }

    function testCannotExecuteWithoutQuorum() public {
        arcade.createProposal("Needs Quorum");
        arcade.vote(0, true);

        vm.expectRevert("Quorum not met");
        arcade.execute(0);
    }

    function testOnlyOwnerCanAddMember() public {
        vm.prank(attacker);
        vm.expectRevert("Not owner");
        arcade.addMember(attacker);
    }
}
