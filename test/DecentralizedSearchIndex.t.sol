// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import "forge-std/Test.sol";
import "../src/OperatorPrivileges.sol";
import "../src/DecentralizedSearchIndex.sol";

contract DecentralizedSearchIndexTest is Test {
    OperatorPrivileges privileges;
    DecentralizedSearchIndex search;
    
    address op = vm.addr(1);
    address user = vm.addr(2);
    
    bytes32 constant QUERY = keccak256("best pizza in malolos");
    string constant URL = "https://pizza-recommendation-blog.com";

    function setUp() public {
        privileges = new OperatorPrivileges();
        privileges.addOperator(op);
        search = new DecentralizedSearchIndex(address(privileges));
    }

    function testAddAndUpvoteResult() public {
        // Operator adds pure link
        vm.prank(op);
        search.addResult(QUERY, URL);
        
        bytes32 urlHash = keccak256(abi.encodePacked(URL));
        
        // User upvotes
        vm.prank(user);
        search.upvoteResult(QUERY, urlHash);

        DecentralizedSearchIndex.SearchResult[] memory results = search.getResults(QUERY);
        assertEq(results.length, 1);
        assertEq(results[0].upvotes, 1);
        assertEq(results[0].url, URL);
    }

    function testCannotDuplicateURL() public {
        vm.startPrank(op);
        search.addResult(QUERY, URL);
        
        vm.expectRevert("URL already indexed for this query");
        search.addResult(QUERY, URL);
        vm.stopPrank();
    }
}
