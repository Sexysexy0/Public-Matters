// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import "./OperatorPrivileges.sol";

/**
 * @title AIAgentGuardianRegistry
 * @notice Enforces that AI Agents cannot act autonomously. 
 *         Every AI must have a Human Guardian (Operator). 
 *         Critical actions (like spawning new AI) require the Guardian's approval.
 */
contract AIAgentGuardianRegistry {
    OperatorPrivileges public immutable privileges;

    struct Delegation {
        address humanGuardian;
        bool isApproved;     // Has the human approved this specific AI to act?
        uint256 dailyQuota;  // Limit how many actions the AI can do
        uint256 actionsUsed;
    }

    mapping(address => Delegation) public agentDelegations;
    mapping(address => mapping(bytes32 => bool)) public pendingActions; // AI => actionHash => approved

    event GuardianAssigned(address indexed aiAgent, address indexed humanGuardian);
    event ActionApproved(address indexed aiAgent, bytes32 indexed actionHash);
    event ActionExecuted(address indexed aiAgent, bytes32 indexed actionHash);

    modifier onlyOperator() {
        require(privileges.isOperator(msg.sender), "Not authorized operator");
        _;
    }

    constructor(address _privileges) {
        require(_privileges != address(0), "privileges=0");
        privileges = OperatorPrivileges(_privileges);
    }

    /**
     * @notice A Human Operator becomes the Guardian of an AI Agent.
     */
    function assignGuardian(address aiAgent, uint256 dailyQuota) external onlyOperator {
        require(aiAgent != address(0), "aiAgent=0");
        agentDelegations[aiAgent] = Delegation({
            humanGuardian: msg.sender,
            isApproved: true,
            dailyQuota: dailyQuota,
            actionsUsed: 0
        });
        emit GuardianAssigned(aiAgent, msg.sender);
    }

    /**
     * @notice AI Agent proposes an action. Guardian must approve it first.
     */
    function proposeAction(bytes32 actionHash) external {
        Delegation memory d = agentDelegations[msg.sender];
        require(d.isApproved, "AI Agent has no active guardian");
        // AI marks the action as pending (cannot execute yet)
        pendingActions[msg.sender][actionHash] = false; 
    }

    /**
     * @notice Human Guardian approves the AI's action (On Behalf Of).
     */
    function approveAction(address aiAgent, bytes32 actionHash) external onlyOperator {
        require(agentDelegations[aiAgent].humanGuardian == msg.sender, "Only the assigned guardian can approve");
        pendingActions[aiAgent][actionHash] = true;
        emit ActionApproved(aiAgent, actionHash);
    }

    /**
     * @notice AI Agent executes the action. Requires prior human approval.
     */
    function executeAction(bytes32 actionHash) external {
        Delegation storage d = agentDelegations[msg.sender];
        require(d.isApproved, "AI Agent has no active guardian");
        require(pendingActions[msg.sender][actionHash], "Action not approved by human guardian");
        require(d.actionsUsed < d.dailyQuota, "Daily quota exceeded");

        d.actionsUsed++;
        pendingActions[msg.sender][actionHash] = false; // Consume approval
        
        emit ActionExecuted(msg.sender, actionHash);
        // Logic for actual execution goes here (e.g., calling another contract)
    }

    /**
     * @notice Human Guardian can revoke AI autonomy instantly.
     */
    function revokeGuardian(address aiAgent) external onlyOperator {
        require(agentDelegations[aiAgent].humanGuardian == msg.sender, "Not the guardian");
        agentDelegations[aiAgent].isApproved = false;
    }
}
