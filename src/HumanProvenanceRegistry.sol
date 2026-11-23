// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import "./OperatorPrivileges.sol";
import "./CivicSovereigntyRegistry.sol";

/**
 * @title HumanProvenanceRegistry
 * @notice The on-chain backend for a "Proof of Human" browser extension.
 *         Creators register the hash of their media before publishing.
 *         Extensions can query this to verify authenticity.
 */
contract HumanProvenanceRegistry {
    OperatorPrivileges public immutable privileges;
    CivicSovereigntyRegistry public immutable civic;

    struct ContentRecord {
        address creator;
        bytes32 contentHash;
        uint256 registeredAt;
        bool exists;
    }

    mapping(bytes32 => ContentRecord) public records; // contentHash => Record

    event HumanContentRegistered(bytes32 indexed contentHash, address indexed creator);

    modifier onlyOperator() {
        require(privileges.isOperator(msg.sender), "Not authorized operator");
        _;
    }

    constructor(address _privileges, address _civic) {
        require(_privileges != address(0), "privileges=0");
        require(_civic != address(0), "civic=0");
        privileges = OperatorPrivileges(_privileges);
        civic = CivicSovereigntyRegistry(_civic);
    }

    /**
     * @notice Register a piece of media/text as human-made.
     * @dev The creator MUST be a registered citizen in CivicSovereigntyRegistry.
     * @param contentHash The keccak256 hash of the media file.
     */
    function registerHumanContent(bytes32 contentHash) external {
        // Verify that the sender is a registered human citizen
        CivicSovereigntyRegistry.Citizen memory citizen = civic.getCitizen(msg.sender);
        require(citizen.isRegistered, "Only registered citizens can verify content");
        
        require(!records[contentHash].exists, "Content already registered");

        records[contentHash] = ContentRecord({
            creator: msg.sender,
            contentHash: contentHash,
            registeredAt: block.timestamp,
            exists: true
        });

        emit HumanContentRegistered(contentHash, msg.sender);
    }

    /**
     * @notice Used by the browser extension to check if content is real.
     */
    function isHumanContent(bytes32 contentHash) external view returns (bool) {
        return records[contentHash].exists;
    }
}
