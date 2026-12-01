// SPDX-License-Identifier: MIT
pragma solidity 0.8.35;

/// @title GlobalAssetRegistry
/// @notice Bitmapped access control with persistent approval epochs.
contract GlobalAssetRegistry {
    uint256 public constant ROLE_EMPEROR = 1 << 0;
    uint256 public constant ROLE_STEWARD = 1 << 1;
    uint256 public constant ROLE_AUDITOR = 1 << 2;
    uint256 public constant ROLE_ESCROW_AGENT = 1 << 3;

    enum AssetType {
        RealEstate,
        BusinessHoldings,
        Infrastructure,
        SovereignDebt
    }

    enum AssetStatus {
        Proposed,
        Active,
        Frozen,
        Liquidation
    }

    struct AssetBrick {
        address steward;
        uint16 countryCode;
        AssetType assetType;
        AssetStatus status;
        uint8 approvalThreshold;
        uint256 valuation;
    }

    mapping(bytes32 => AssetBrick) public assets;
    mapping(address => uint256) public userRoles;

    mapping(bytes32 => uint256) public approvalEpoch;
    mapping(bytes32 => uint256) public approvalCount;
    mapping(bytes32 => mapping(uint256 => mapping(address => bool))) public approvals;

    event AssetBrickCreated(bytes32 indexed assetId, AssetType assetType, address indexed steward);
    event AccessMatrixUpdated(address indexed entity, uint256 newRoleBitmap);
    event TransientApprovalRecorded(bytes32 indexed assetId, address indexed approver, uint256 currentCount);
    event ActionExecuted(bytes32 indexed assetId, address target, bool success);

    modifier onlyRole(uint256 roleBit) {
        require((userRoles[msg.sender] & roleBit) != 0, "UNAUTHORIZED_ROLE");
        _;
    }

    constructor() {
        userRoles[msg.sender] = ROLE_EMPEROR;
        emit AccessMatrixUpdated(msg.sender, ROLE_EMPEROR);
    }

    function setEntityRoles(address entity, uint256 roleBitmap) external onlyRole(ROLE_EMPEROR) {
        userRoles[entity] = roleBitmap;
        emit AccessMatrixUpdated(entity, roleBitmap);
    }

    function initializeAssetBrick(
        bytes32 assetId,
        AssetType assetType,
        uint16 countryCode,
        address steward,
        uint8 approvalThreshold,
        uint256 valuation
    ) external onlyRole(ROLE_EMPEROR) {
        require(assets[assetId].steward == address(0), "ASSET_EXISTS");
        require(steward != address(0), "INVALID_STEWARD");
        require(approvalThreshold > 0, "INVALID_THRESHOLD");

        assets[assetId] = AssetBrick({
            steward: steward,
            countryCode: countryCode,
            assetType: assetType,
            status: AssetStatus.Active,
            approvalThreshold: approvalThreshold,
            valuation: valuation
        });

        emit AssetBrickCreated(assetId, assetType, steward);
    }

    function recordTransientApproval(bytes32 assetId) external {
        require(userRoles[msg.sender] != 0, "NO_REGISTERED_ROLE");

        uint256 epoch = approvalEpoch[assetId];
        require(!approvals[assetId][epoch][msg.sender], "ALREADY_APPROVED");

        approvals[assetId][epoch][msg.sender] = true;
        approvalCount[assetId] += 1;

        emit TransientApprovalRecorded(assetId, msg.sender, approvalCount[assetId]);
    }

    function validateAndExecute(bytes32 assetId, address target, bytes calldata payload)
        external
        onlyRole(ROLE_ESCROW_AGENT)
        returns (bool success)
    {
        AssetBrick memory brick = assets[assetId];
        require(brick.steward != address(0), "ASSET_NOT_FOUND");
        require(brick.status == AssetStatus.Active, "ASSET_NOT_ACTIVE");
        require(approvalCount[assetId] >= brick.approvalThreshold, "INSUFFICIENT_APPROVALS");

        approvalEpoch[assetId] += 1;
        approvalCount[assetId] = 0;

        (success,) = target.call(payload);
        require(success, "EXECUTION_FAILED");

        emit ActionExecuted(assetId, target, success);
    }

    function getTransientApprovals(bytes32 assetId) external view returns (uint256) {
        return approvalCount[assetId];
    }
}
