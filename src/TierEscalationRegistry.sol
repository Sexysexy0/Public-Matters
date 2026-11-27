// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import "./OperatorPrivileges.sol";

/**
 * @title TierEscalationRegistry
 * @notice Enforces Lean Six Sigma escalation gates for customer support.
 *         AI can handle Tier 1, but Tier 2 MUST escalate to a human
 *         after a maximum number of attempts. Prevents LTV bleed.
 */
contract TierEscalationRegistry {
    OperatorPrivileges public immutable privileges;

    enum Tier {
        TIER_1, // Tier 1: routine, Tier 2: exception/frustrated
        TIER_2
    }
    enum Handler {
        AI,
        HUMAN
    }

    struct Ticket {
        bytes32 id;
        Tier tier;
        Handler currentHandler;
        uint256 aiAttempts;
        uint256 satisfaction;
        uint256 openedAt;
        uint256 closedAt;
        bool isClosed;
        bool escalated;
        address assignedHuman;
    }

    struct Agent {
        uint256 humanResolutions;
        uint256 escalationsHandled;
        uint256 totalSatisfaction;
    }

    mapping(bytes32 => Ticket) public tickets;
    mapping(address => Agent) public agents;
    uint256 public totalTickets;
    uint256 public totalEscalations;

    // Escalation gate thresholds
    uint256 public constant MAX_AI_ATTEMPTS_TIER2 = 3;
    uint256 public constant MIN_SATISFACTION_THRESHOLD = 60;

    event TicketOpened(bytes32 indexed id, Tier tier);
    event AIHandled(bytes32 indexed id, uint256 attempt);
    event EscalatedToHuman(bytes32 indexed id, address indexed agent, string reason);
    event TicketClosed(bytes32 indexed id, Handler handler, uint256 satisfaction);
    event CriticalDefectFlagged(bytes32 indexed id, uint256 satisfaction);

    modifier onlyOperator() {
        require(privileges.isOperator(msg.sender), "Not authorized operator");
        _;
    }

    constructor(address _privileges) {
        require(_privileges != address(0), "privileges=0");
        privileges = OperatorPrivileges(_privileges);
    }

    /**
     * @notice Open a new support ticket.
     * @dev Tier is decided at open-time (based on customer sentiment, VIP status, etc.)
     */
    function openTicket(bytes32 ticketId, Tier tier) external onlyOperator {
        require(tickets[ticketId].openedAt == 0, "Ticket exists");
        totalTickets++;
        tickets[ticketId] = Ticket({
            id: ticketId,
            tier: tier,
            currentHandler: Handler.AI,
            aiAttempts: 0,
            satisfaction: 0,
            openedAt: block.timestamp,
            closedAt: 0,
            isClosed: false,
            escalated: false,
            assignedHuman: address(0)
        });
        emit TicketOpened(ticketId, tier);
    }

    /**
     * @notice Log an AI handling attempt.
     * @dev THE ESCALATION GATE: Reverts if Tier 2 ticket exceeds AI attempts.
     */
    function logAIAttempt(bytes32 ticketId) external onlyOperator {
        Ticket storage t = tickets[ticketId];
        require(!t.isClosed, "Ticket closed");
        require(!t.escalated, "Already escalated");

        t.aiAttempts++;
        emit AIHandled(ticketId, t.aiAttempts);

        if (t.tier == Tier.TIER_2 && t.aiAttempts >= MAX_AI_ATTEMPTS_TIER2) {
            revert("AI violated escalation gate - must escalate to human");
        }
    }

    /**
     * @notice Force escalation to a human operator (Tier 2 ownership).
     */
    function escalateToHuman(bytes32 ticketId, address agent, string calldata reason) external onlyOperator {
        Ticket storage t = tickets[ticketId];
        require(!t.isClosed, "Ticket closed");
        require(!t.escalated, "Already escalated");
        require(agent != address(0), "agent=0");

        t.escalated = true;
        t.currentHandler = Handler.HUMAN;
        t.assignedHuman = agent;

        agents[agent].escalationsHandled++;
        totalEscalations++;

        emit EscalatedToHuman(ticketId, agent, reason);
    }

    /**
     * @notice Close the ticket with a satisfaction score (0-100).
     * @dev If Tier 2 closed by AI below threshold -> Critical Defect Flagged.
     */
    function closeTicket(bytes32 ticketId, uint256 satisfaction) external onlyOperator {
        Ticket storage t = tickets[ticketId];
        require(!t.isClosed, "Already closed");
        require(satisfaction <= 100, "Invalid satisfaction");

        t.isClosed = true;
        t.satisfaction = satisfaction;
        t.closedAt = block.timestamp;

        if (t.currentHandler == Handler.HUMAN) {
            Agent storage a = agents[t.assignedHuman];
            a.humanResolutions++;
            a.totalSatisfaction += satisfaction;
        }

        // Detect the LTV bleed: Tier 2 closed by AI with low satisfaction
        if (t.tier == Tier.TIER_2 && t.currentHandler == Handler.AI && satisfaction < MIN_SATISFACTION_THRESHOLD) {
            emit CriticalDefectFlagged(ticketId, satisfaction);
        }

        emit TicketClosed(ticketId, t.currentHandler, satisfaction);
    }

    function getTicket(bytes32 ticketId) external view returns (Ticket memory) {
        return tickets[ticketId];
    }

    function getAgent(address agent) external view returns (Agent memory) {
        return agents[agent];
    }
}
