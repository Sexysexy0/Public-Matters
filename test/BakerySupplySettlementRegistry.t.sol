// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "../src/OperatorPrivilegesV2.sol";
import "../src/BakerySupplySettlementRegistry.sol";

interface Vm {
    function prank(address) external;
    function expectRevert(bytes4) external;
    function expectRevert(bytes calldata) external;
}

contract BakerySupplySettlementRegistryTest {
    Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));

    OperatorPrivilegesV2 priv;
    BakerySupplySettlementRegistry reg;

    bytes32 constant BATCH_1 = keccak256("BAKERY-BATCH-AM-001");
    bytes32 constant BATCH_2 = keccak256("BAKERY-BATCH-PM-002");
    bytes32 constant TERMS_HASH = keccak256("consignment-terms-v1");
    bytes32 constant REASON_HASH = keccak256("verified-stale-return-cap");
    bytes32 constant RESOLUTION_HASH = keccak256("agreed-settlement-hash");

    function setUp() public {
        priv = new OperatorPrivilegesV2();
        reg = new BakerySupplySettlementRegistry(address(priv));
    }

    function testSettleBatchClean() public {
        reg.recordBatch(BATCH_1, TERMS_HASH, 10_000e18);
        reg.settleBatch(BATCH_1, 0, bytes32(0));

        BakerySupplySettlementRegistry.SupplyBatch memory b = reg.getBatch(BATCH_1);
        require(b.status == BakerySupplySettlementRegistry.BatchStatus.Settled, "expected Settled");
        require(b.deductionAmount == 0, "expected zero deduction");
    }

    function testDisputeAndResolveBatch() public {
        reg.recordBatch(BATCH_2, TERMS_HASH, 5_000e18);
        reg.flagDispute(BATCH_2, 1_000e18, REASON_HASH);

        BakerySupplySettlementRegistry.SupplyBatch memory disputed = reg.getBatch(BATCH_2);
        require(disputed.status == BakerySupplySettlementRegistry.BatchStatus.Disputed, "expected Disputed");

        reg.resolveDispute(BATCH_2, 400e18, RESOLUTION_HASH);
        BakerySupplySettlementRegistry.SupplyBatch memory resolved = reg.getBatch(BATCH_2);
        require(resolved.status == BakerySupplySettlementRegistry.BatchStatus.Resolved, "expected Resolved");
        require(resolved.deductionAmount == 400e18, "wrong final deduction");
    }

    function testRevertDeductionExceedsGross() public {
        reg.recordBatch(BATCH_1, TERMS_HASH, 1_000e18);

        vm.expectRevert(BakerySupplySettlementRegistry.InvalidDeduction.selector);
        reg.settleBatch(BATCH_1, 1_001e18, REASON_HASH);
    }

    function testRevertUnauthorizedCaller() public {
        vm.prank(address(0xCAFE));
        vm.expectRevert(BakerySupplySettlementRegistry.Unauthorized.selector);
        reg.recordBatch(BATCH_1, TERMS_HASH, 1_000e18);
    }
}
