// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import "./OperatorPrivileges.sol";

/**
 * @title DecentralizedSearchIndex
 * @notice A pure, human-curated search index. No AI summaries, just raw links.
 *         Answers the demand for "non-AI Google".
 */
contract DecentralizedSearchIndex {
    OperatorPrivileges public immutable privileges;

    struct SearchResult {
        bytes32 urlHash;      // Hash of the URL
        string url;           // The actual URL (or IPFS hash if you want full decentralization)
        address curator;      // Human who added it
        uint256 upvotes;
        uint256 timestamp;
    }

    // queryHash => list of search results
    mapping(bytes32 => SearchResult[]) public searchIndex;
    
    // Prevent double upvoting
    mapping(bytes32 => mapping(address => bool)) public hasUpvoted;
    
    // Track if a URL is already added for a query to prevent spam
    mapping(bytes32 => mapping(bytes32 => bool)) public urlExists;

    event ResultAdded(bytes32 indexed queryHash, bytes32 indexed urlHash, string url, address indexed curator);
    event ResultUpvoted(bytes32 indexed queryHash, bytes32 indexed urlHash, uint256 newTotal);

    modifier onlyOperator() {
        require(privileges.isOperator(msg.sender), "Not authorized operator");
        _;
    }

    constructor(address _privileges) {
        require(_privileges != address(0), "privileges=0");
        privileges = OperatorPrivileges(_privileges);
    }

    /**
     * @notice Add a pure, unsummarized link to the index.
     */
    function addResult(bytes32 queryHash, string calldata url) external onlyOperator {
        bytes32 urlHash = keccak256(abi.encodePacked(url));
        require(!urlExists[queryHash][urlHash], "URL already indexed for this query");
        
        urlExists[queryHash][urlHash] = true;
        searchIndex[queryHash].push(SearchResult({
            urlHash: urlHash,
            url: url,
            curator: msg.sender,
            upvotes: 0,
            timestamp: block.timestamp
        }));

        emit ResultAdded(queryHash, urlHash, url, msg.sender);
    }

    /**
     * @notice Anyone can upvote a helpful human-curated link.
     */
    function upvoteResult(bytes32 queryHash, bytes32 urlHash) external {
        require(!hasUpvoted[urlHash][msg.sender], "Already upvoted");
        hasUpvoted[urlHash][msg.sender] = true;

        SearchResult[] storage results = searchIndex[queryHash];
        for (uint256 i = 0; i < results.length; i++) {
            if (results[i].urlHash == urlHash) {
                results[i].upvotes++;
                emit ResultUpvoted(queryHash, urlHash, results[i].upvotes);
                return;
            }
        }
        revert("Result not found");
    }

    function getResults(bytes32 queryHash) external view returns (SearchResult[] memory) {
        return searchIndex[queryHash];
    }
}
