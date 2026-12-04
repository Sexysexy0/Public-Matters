// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * @title MSMERescueProtocol
 * @notice Protects small businesses from rising raw material costs, third-party app commissions,
 *         and cashflow depletion via:
 *         1. Cooperative Bulk Supply Pooling (wholesale group buying)
 *         2. Automated COGS & OpEx Margin Guard (working capital isolation)
 *         3. Zero-Commission Direct-to-Suki Loyalty Network
 */
contract MSMERescueProtocol is AccessControl, ReentrancyGuard {
    using SafeERC20 for IERC20;

    bytes32 public constant COORDINATOR_ROLE = keccak256("COORDINATOR_ROLE");
    uint256 public constant BPS_DENOMINATOR = 10_000;

    // --- 1. Cooperative Bulk Supply Pool ---
    struct BulkPool {
        string itemName;        // e.g., "Beef Patties & Buns Wholesale Pack"
        address token;          // Stablecoin (USDC/USDT)
        address supplier;       // Verified wholesale distributor
        uint256 targetAmount;   // Wholesale minimum order threshold
        uint256 pooledAmount;   // Current total committed by MSMEs
        uint256 deadline;
        bool settled;
        bool cancelled;
    }

    uint256 public nextPoolId;
    mapping(uint256 => BulkPool) public bulkPools;
    mapping(uint256 => mapping(address => uint256)) public merchantContributions;

    // --- 2. Merchant Margin & OpEx Guard ---
    struct MerchantConfig {
        bool registered;
        string businessName;
        address cogsVault;      // Locked for next-day ingredients/raw materials
        address opexVault;      // Locked for rent, electricity, wages
        address profitVault;    // Net buffer
        uint256 cogsBps;        // e.g., 4500 (45%)
        uint256 opexBps;        // e.g., 3000 (30%)
        uint256 sukiRebateBps;  // e.g., 500 (5% direct customer cashback)
    }

    mapping(address => MerchantConfig) public merchants;

    // --- 3. Zero-Commission Suki Loyalty Credits ---
    mapping(address => uint256) public sukiCredits;

    event BulkPoolCreated(uint256 indexed poolId, string itemName, address indexed supplier, uint256 targetAmount);
    event BulkOrderCommitted(uint256 indexed poolId, address indexed merchant, uint256 amount, uint256 totalPooled);
    event BulkPoolSettled(uint256 indexed poolId, address indexed supplier, uint256 totalReleased);
    event BulkPoolRefunded(uint256 indexed poolId, address indexed merchant, uint256 amount);
    event MerchantRegistered(address indexed merchant, string businessName, uint256 cogsBps, uint256 opexBps);
    event ZeroCommissionSaleSettled(
        address indexed merchant,
        address indexed customer,
        uint256 grossSale,
        uint256 cogsReserved,
        uint256 opexReserved,
        uint256 netProfit,
        uint256 sukiPointsEarned
    );
    event SukiCreditsRedeemed(address indexed customer, address indexed merchant, uint256 creditsUsed);

    constructor(address _admin, address _coordinator) {
        require(_admin != address(0) && _coordinator != address(0), "Zero address");
        _grantRole(DEFAULT_ADMIN_ROLE, _admin);
        _grantRole(COORDINATOR_ROLE, _coordinator);
    }

    // =============================================================
    // MODULE 1: COOPERATIVE BULK SUPPLY POOLING
    // =============================================================

    function createBulkPool(
        string calldata itemName,
        address token,
        address supplier,
        uint256 targetAmount,
        uint256 durationSeconds
    ) external onlyRole(COORDINATOR_ROLE) returns (uint256 poolId) {
        require(token != address(0) && supplier != address(0), "Zero address");
        require(targetAmount > 0 && durationSeconds > 0, "Invalid params");

        poolId = nextPoolId++;
        bulkPools[poolId] = BulkPool({
            itemName: itemName,
            token: token,
            supplier: supplier,
            targetAmount: targetAmount,
            pooledAmount: 0,
            deadline: block.timestamp + durationSeconds,
            settled: false,
            cancelled: false
        });

        emit BulkPoolCreated(poolId, itemName, supplier, targetAmount);
    }

    function commitToBulkPool(uint256 poolId, uint256 amount) external nonReentrant {
        BulkPool storage pool = bulkPools[poolId];
        require(!pool.settled && !pool.cancelled, "Pool closed");
        require(block.timestamp <= pool.deadline, "Pool expired");
        require(amount > 0, "Zero amount");

        IERC20(pool.token).safeTransferFrom(msg.sender, address(this), amount);
        merchantContributions[poolId][msg.sender] += amount;
        pool.pooledAmount += amount;

        emit BulkOrderCommitted(poolId, msg.sender, amount, pool.pooledAmount);
    }

    function settleBulkPool(uint256 poolId) external onlyRole(COORDINATOR_ROLE) nonReentrant {
        BulkPool storage pool = bulkPools[poolId];
        require(!pool.settled && !pool.cancelled, "Already finalized");
        require(pool.pooledAmount >= pool.targetAmount, "Target wholesale volume not reached");

        pool.settled = true;
        IERC20(pool.token).safeTransfer(pool.supplier, pool.pooledAmount);

        emit BulkPoolSettled(poolId, pool.supplier, pool.pooledAmount);
    }

    function cancelAndRefundBulkPool(uint256 poolId, address merchant) external nonReentrant {
        BulkPool storage pool = bulkPools[poolId];
        require(!pool.settled, "Already settled");
        if (!pool.cancelled) {
            require(block.timestamp > pool.deadline || hasRole(COORDINATOR_ROLE, msg.sender), "Active pool");
            pool.cancelled = true;
        }

        uint256 refund = merchantContributions[poolId][merchant];
        require(refund > 0, "Nothing to refund");
        merchantContributions[poolId][merchant] = 0;

        IERC20(pool.token).safeTransfer(merchant, refund);
        emit BulkPoolRefunded(poolId, merchant, refund);
    }

    // =============================================================
    // MODULE 2 & 3: ZERO-COMMISSION SUKI SALE + COGS/OPEX GUARD
    // =============================================================

    function registerMerchant(
        string calldata businessName,
        address cogsVault,
        address opexVault,
        address profitVault,
        uint256 cogsBps,
        uint256 opexBps,
        uint256 sukiRebateBps
    ) external {
        require(cogsVault != address(0) && opexVault != address(0) && profitVault != address(0), "Zero vault");
        require(cogsBps + opexBps <= BPS_DENOMINATOR, "Allocation exceeds 100%");
        require(sukiRebateBps <= 2_000, "Max 20% rebate");

        merchants[msg.sender] = MerchantConfig({
            registered: true,
            businessName: businessName,
            cogsVault: cogsVault,
            opexVault: opexVault,
            profitVault: profitVault,
            cogsBps: cogsBps,
            opexBps: opexBps,
            sukiRebateBps: sukiRebateBps
        });

        emit MerchantRegistered(msg.sender, businessName, cogsBps, opexBps);
    }

    /**
     * @notice Processes a 0%-platform-commission customer order, auto-splits merchant working capital
     *         into COGS/OpEx/Profit vaults, and credits on-chain Suki loyalty points.
     */
    function processDirectSukiOrder(
        address merchant,
        address token,
        uint256 grossSale,
        uint256 creditsToRedeem
    ) external nonReentrant {
        MerchantConfig memory cfg = merchants[merchant];
        require(cfg.registered, "Merchant not registered");
        require(grossSale > 0, "Zero sale");

        if (creditsToRedeem > 0) {
            require(sukiCredits[msg.sender] >= creditsToRedeem, "Insufficient suki credits");
            require(creditsToRedeem <= grossSale / 2, "Max 50% credit redemption per order");
            sukiCredits[msg.sender] -= creditsToRedeem;
            emit SukiCreditsRedeemed(msg.sender, merchant, creditsToRedeem);
        }

        uint256 payableAmount = grossSale - creditsToRedeem;
        IERC20(token).safeTransferFrom(msg.sender, address(this), payableAmount);

        uint256 cogsAmt = (payableAmount * cfg.cogsBps) / BPS_DENOMINATOR;
        uint256 opexAmt = (payableAmount * cfg.opexBps) / BPS_DENOMINATOR;
        uint256 profitAmt = payableAmount - cogsAmt - opexAmt;

        if (cogsAmt > 0) IERC20(token).safeTransfer(cfg.cogsVault, cogsAmt);
        if (opexAmt > 0) IERC20(token).safeTransfer(cfg.opexVault, opexAmt);
        if (profitAmt > 0) IERC20(token).safeTransfer(cfg.profitVault, profitAmt);

        uint256 earnedCredits = (payableAmount * cfg.sukiRebateBps) / BPS_DENOMINATOR;
        sukiCredits[msg.sender] += earnedCredits;

        emit ZeroCommissionSaleSettled(
            merchant,
            msg.sender,
            payableAmount,
            cogsAmt,
            opexAmt,
            profitAmt,
            earnedCredits
        );
    }
}
