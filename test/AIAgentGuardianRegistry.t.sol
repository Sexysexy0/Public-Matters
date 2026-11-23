// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import "forge-std/Test.sol";
import "../src/OperatorPrivileges.sol";
import "../src/AIAgentGuardianRegistry.sol";

contract AIAgentGuardianRegistryTest is Test {
    OperatorPrivileges privileges;
    AIAgentGuardianRegistry guardianRegistry;
    
    address humanGuardian = vm.addr(1);
    address aiAgent = vm.addr(2);
    bytes32 constant ACTION = keccak256("Spawn-New-Agent");

    function setUp() public {
        privileges = new OperatorPrivileges();
        privileges.addOperator(humanGuardian);
        guardianRegistry = new AIAgentGuardianRegistry(address(privileges));
    }

    function testHumanApprovesAIAction() public {
        // 1. Human assigns themselves as Guardian
        vm.prank(humanGuardian);
        guardianRegistry.assignGuardian(aiAgent, 5);

        // 2. AI proposes action
        vm.prank(aiAgent);
        guardianRegistry.proposeAction(ACTION);

        // 3. Human approves
        vm.prank(humanGuardian);
        guardianRegistry.approveAction(aiAgent, ACTION);

        // 4. AI executes
        vm.prank(aiAgent);
        guardianRegistry.executeAction(ACTION);
        
        (,,, uint256 actionsUsed) = guardianRegistry.agentDelegations(aiAgent);
        assertEq(actionsUsed, 1);
    }

    function testAICannotExecuteWithoutHuman() public {
        vm.prank(humanGuardian);
        guardianRegistry.assignGuardian(aiAgent, 5);

        vm.prank(aiAgent);
        guardianRegistry.proposeAction(ACTION);

        // AI tries to execute without human approval
        vm.prank(aiAgent);
        vm.expectRevert("Action not approved by human guardian");
        guardianRegistry.executeAction(ACTION);
    }

    function testHumanRevokesAIAutonomy() public {
        vm.prank(humanGuardian);
        guardianRegistry.assignGuardian(aiAgent, 5);

        vm.prank(humanGuardian);
        guardianRegistry.revokeGuardian(aiAgent);

        vm.prank(aiAgent);
        vm.expectRevert("AI Agent has no active guardian");
        guardianRegistry.proposeAction(ACTION);
    }
}
