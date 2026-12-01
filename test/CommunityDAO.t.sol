// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "forge-std/Test.sol";
import "../contracts/community/CommunityDAO.sol";

contract CommunityDAOTest is Test {
    CommunityDAO dao;
    address alice = address(0xA11CE);
    address bob = address(0xB0B);
    address attacker = address(0xBAD);

    function setUp() public {
        address[] memory members = new address[](2);
        members[0] = alice;
        members[1] = bob;
        dao = new CommunityDAO(members);
        dao.setQuorum(2);
    }

    function testOnlyOwnerCanAddMember() public {
        vm.prank(attacker);
        vm.expectRevert("Not owner");
        dao.addMember(attacker);
        assertFalse(dao.isMember(attacker));
    }

    function testOwnerCanAddAndRemoveMember() public {
        dao.addMember(attacker);
        assertTrue(dao.isMember(attacker));
        dao.removeMember(attacker);
        assertFalse(dao.isMember(attacker));
    }

    function testRemovedMemberCannotVote() public {
        dao.removeMember(bob);
        vm.prank(bob);
        vm.expectRevert("Not a member");
        dao.vote(1, true);
    }

    function testMemberCanVoteOnce() public {
        vm.prank(alice);
        dao.createProposal("Test proposal");
        vm.prank(alice);
        dao.vote(1, true);
        assertEq(dao.getProposal(1).voteCount, 1);
        vm.prank(alice);
        vm.expectRevert("Already voted");
        dao.vote(1, true);
    }

    function testCannotExecuteBeforeDeadline() public {
        vm.prank(alice);
        dao.createProposal("Test proposal");
        vm.expectRevert("Voting not ended");
        dao.executeProposal(1);
    }

    function testCannotExecuteWithoutQuorum() public {
        vm.prank(alice);
        dao.createProposal("Test proposal");
        vm.prank(alice);
        dao.vote(1, true);
        vm.warp(block.timestamp + 8 days);
        vm.expectRevert("Quorum not met");
        dao.executeProposal(1);
    }

    function testAgainstMajorityCannotExecute() public {
        vm.prank(alice);
        dao.createProposal("Test proposal");
        vm.prank(alice);
        dao.vote(1, false);
        vm.prank(bob);
        dao.vote(1, false);
        vm.warp(block.timestamp + 8 days);
        vm.expectRevert("Proposal rejected");
        dao.executeProposal(1);
    }

    function testSupportMajorityExecutes() public {
        vm.prank(alice);
        dao.createProposal("Test proposal");
        vm.prank(alice);
        dao.vote(1, true);
        vm.prank(bob);
        dao.vote(1, true);
        vm.warp(block.timestamp + 8 days);
        dao.executeProposal(1);
        assertTrue(dao.getProposal(1).executed);
    }
}
