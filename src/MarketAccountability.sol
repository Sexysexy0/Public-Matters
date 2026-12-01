// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";

contract MarketAccountability is Ownable {
    event FundingAllocated(address indexed department, uint256 amount, uint256 performanceScore);

    mapping(address => uint256) public performanceScores;

    constructor() Ownable(msg.sender) {}

    function setPerformanceScore(address dept, uint256 score) public onlyOwner {
        require(dept != address(0), "Invalid department");
        require(score <= 100, "Score above 100");
        performanceScores[dept] = score;
    }

    function allocateFunding(address dept, uint256 baseAmount) public onlyOwner {
        uint256 score = performanceScores[dept];
        uint256 adjusted = baseAmount * score / 100;
        emit FundingAllocated(dept, adjusted, score);
    }
}
