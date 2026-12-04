// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

contract TaxAwareTreasuryRouter is AccessControl, ReentrancyGuard {
    using SafeERC20 for IERC20;

    bytes32 public constant EXECUTOR_ROLE = keccak256("EXECUTOR_ROLE");
    bytes32 public constant POLICY_ADMIN_ROLE = keccak256("POLICY_ADMIN_ROLE");

    uint256 public constant BPS_DENOMINATOR = 10_000;
    uint256 public constant MAX_WITHHOLDING_BPS = 3_500;

    uint256 public domesticVatBps = 1_200;
    uint256 public withholdingReserveBps = 800;
    uint256 public opsAllocationBps = 3_000;

    address public taxReserveVault;
    address public opsBudgetVault;
    address public corporateTreasury;

    struct SettlementRecord {
        address token;
        uint256 grossAmount;
        uint256 vatCarvedOut;
        uint256 taxReserved;
        uint256 opsAllocated;
        uint256 netTreasury;
        bool isDomesticPH;
        bytes32 referenceHash;
        uint256 timestamp;
    }

    SettlementRecord[] public settlements;

    event RevenueRouted(
        uint256 indexed settlementId,
        address indexed payer,
        uint256 grossAmount,
        uint256 vatCarvedOut,
        uint256 taxReserved,
        uint256 netTreasury,
        bool isDomesticPH,
        bytes32 referenceHash
    );
    event AuditablePayout(
        address indexed recipient,
        address indexed token,
        uint256 netAmount,
        uint256 taxWithheld,
        bytes32 invoiceHash,
        string category
    );
    event PolicyUpdated(uint256 domesticVatBps, uint256 withholdingReserveBps, uint256 opsAllocationBps);
    event VaultsUpdated(address taxReserveVault, address opsBudgetVault, address corporateTreasury);

    constructor(
        address _admin,
        address _executor,
        address _taxReserveVault,
        address _opsBudgetVault,
        address _corporateTreasury
    ) {
        require(
            _admin != address(0) && _executor != address(0) && _taxReserveVault != address(0)
                && _opsBudgetVault != address(0) && _corporateTreasury != address(0),
            "Zero address"
        );
        _grantRole(DEFAULT_ADMIN_ROLE, _admin);
        _grantRole(POLICY_ADMIN_ROLE, _admin);
        _grantRole(EXECUTOR_ROLE, _executor);
        taxReserveVault = _taxReserveVault;
        opsBudgetVault = _opsBudgetVault;
        corporateTreasury = _corporateTreasury;
    }

    function routeIncomingRevenue(address token, uint256 grossAmount, bool isDomesticPH, bytes32 referenceHash)
        external
        nonReentrant
        returns (uint256 settlementId)
    {
        require(grossAmount > 0, "Zero amount");
        require(referenceHash != bytes32(0), "Reference hash required");
        IERC20(token).safeTransferFrom(msg.sender, address(this), grossAmount);

        uint256 vatAmount = 0;
        uint256 netOfVat = grossAmount;
        if (isDomesticPH && domesticVatBps > 0) {
            vatAmount = (grossAmount * domesticVatBps) / (BPS_DENOMINATOR + domesticVatBps);
            netOfVat = grossAmount - vatAmount;
        }

        uint256 opsAmount = (netOfVat * opsAllocationBps) / BPS_DENOMINATOR;
        uint256 taxableBase = netOfVat - opsAmount;
        uint256 taxReserveAmount = (taxableBase * withholdingReserveBps) / BPS_DENOMINATOR;
        uint256 retainedTreasury = taxableBase - taxReserveAmount;

        if (vatAmount + taxReserveAmount > 0) {
            IERC20(token).safeTransfer(taxReserveVault, vatAmount + taxReserveAmount);
        }
        if (opsAmount > 0) IERC20(token).safeTransfer(opsBudgetVault, opsAmount);
        if (retainedTreasury > 0) IERC20(token).safeTransfer(corporateTreasury, retainedTreasury);

        settlementId = settlements.length;
        settlements.push(
            SettlementRecord(
                token,
                grossAmount,
                vatAmount,
                taxReserveAmount,
                opsAmount,
                retainedTreasury,
                isDomesticPH,
                referenceHash,
                block.timestamp
            )
        );
        emit RevenueRouted(
            settlementId,
            msg.sender,
            grossAmount,
            vatAmount,
            taxReserveAmount,
            retainedTreasury,
            isDomesticPH,
            referenceHash
        );
    }

    function executeAuditablePayout(
        address token,
        address recipient,
        uint256 grossPayout,
        uint256 withholdingBps,
        bytes32 invoiceHash,
        string calldata category
    ) external onlyRole(EXECUTOR_ROLE) nonReentrant {
        require(recipient != address(0) && grossPayout > 0, "Invalid payout");
        require(invoiceHash != bytes32(0), "Invoice hash required");
        require(withholdingBps <= MAX_WITHHOLDING_BPS, "Withholding cap exceeded");

        uint256 taxWithheld = (grossPayout * withholdingBps) / BPS_DENOMINATOR;
        uint256 netPayout = grossPayout - taxWithheld;

        IERC20(token).safeTransferFrom(msg.sender, address(this), grossPayout);
        if (taxWithheld > 0) IERC20(token).safeTransfer(taxReserveVault, taxWithheld);
        IERC20(token).safeTransfer(recipient, netPayout);

        emit AuditablePayout(recipient, token, netPayout, taxWithheld, invoiceHash, category);
    }

    function updateTaxPolicy(uint256 _domesticVatBps, uint256 _withholdingReserveBps, uint256 _opsAllocationBps)
        external
        onlyRole(POLICY_ADMIN_ROLE)
    {
        require(_opsAllocationBps + _withholdingReserveBps <= BPS_DENOMINATOR, "Invalid allocation");
        domesticVatBps = _domesticVatBps;
        withholdingReserveBps = _withholdingReserveBps;
        opsAllocationBps = _opsAllocationBps;
        emit PolicyUpdated(_domesticVatBps, _withholdingReserveBps, _opsAllocationBps);
    }

    function updateVaults(address _taxReserveVault, address _opsBudgetVault, address _corporateTreasury)
        external
        onlyRole(DEFAULT_ADMIN_ROLE)
    {
        require(
            _taxReserveVault != address(0) && _opsBudgetVault != address(0) && _corporateTreasury != address(0),
            "Zero address"
        );
        taxReserveVault = _taxReserveVault;
        opsBudgetVault = _opsBudgetVault;
        corporateTreasury = _corporateTreasury;
        emit VaultsUpdated(_taxReserveVault, _opsBudgetVault, _corporateTreasury);
    }

    function totalSettlements() external view returns (uint256) {
        return settlements.length;
    }
}
