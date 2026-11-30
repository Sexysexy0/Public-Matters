// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import "forge-std/Test.sol";
import "../src/OperatorPrivileges.sol";
import "../src/sectors/civic-lgu/CivicSovereigntyRegistry.sol";
import "../src/HumanProvenanceRegistry.sol";

contract HumanProvenanceRegistryTest is Test {
    OperatorPrivileges privileges;
    CivicSovereigntyRegistry civic;
    HumanProvenanceRegistry humanRegistry;

    address op = vm.addr(1);
    address humanCreator = vm.addr(2);
    address aiBot = vm.addr(3);

    bytes32 constant CONTENT_HASH = keccak256("Real-Human-Photo.jpg");
    bytes32 constant FAKE_HASH = keccak256("AI-Generated-Deepfake.mp4");

    function setUp() public {
        privileges = new OperatorPrivileges();
        privileges.addOperator(op);

        civic = new CivicSovereigntyRegistry(address(privileges));
        humanRegistry = new HumanProvenanceRegistry(address(privileges), address(civic));

        // Register the human creator in the civic registry
        vm.prank(humanCreator);
        civic.registerCitizen(keccak256("PH-National-ID"), keccak256("Malolos"));
    }

    function testHumanCanRegisterContent() public {
        vm.prank(humanCreator);
        humanRegistry.registerHumanContent(CONTENT_HASH);

        assertTrue(humanRegistry.isHumanContent(CONTENT_HASH));

        // Check creator
        (address creator,,, bool exists) = humanRegistry.records(CONTENT_HASH);
        assertEq(creator, humanCreator);
        assertTrue(exists);
    }

    function testUnregisteredBotCannotVerify() public {
        vm.prank(aiBot); // Not in CivicSovereigntyRegistry
        vm.expectRevert("Only registered citizens can verify content");
        humanRegistry.registerHumanContent(FAKE_HASH);
    }
}
