// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../src/archive/sketches/BluntAdvice.sol";
import "../src/archive/sketches/CommandFeedback.sol";
import "../src/archive/sketches/HistoryLightedPath.sol";
import "../src/archive/sketches/PoliticalEndstate.sol";
import "../src/archive/sketches/DiplomaticNuance.sol";

contract LeadershipSuiteDeploy is Script {
    function run() external {
        vm.startBroadcast();

        BluntAdvice advice = new BluntAdvice();
        CommandFeedback feedback = new CommandFeedback();
        HistoryLightedPath history = new HistoryLightedPath();
        PoliticalEndstate endstate = new PoliticalEndstate();
        DiplomaticNuance nuance = new DiplomaticNuance();

        console.log("BluntAdvice deployed at:", address(advice));
        console.log("CommandFeedback deployed at:", address(feedback));
        console.log("HistoryLightedPath deployed at:", address(history));
        console.log("PoliticalEndstate deployed at:", address(endstate));
        console.log("DiplomaticNuance deployed at:", address(nuance));

        vm.stopBroadcast();
    }
}
