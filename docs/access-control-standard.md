# Access Control Standard

## Three patterns in use

| Pattern | When | Example |
|---|---|---|
| `onlyOperator` (OPV2) | Default for new contracts | CityCellRegistry |
| `onlyOwner` (Ownable) | NFT collections only | ContentOwnershipRegistry |
| `onlyAdmin` (custom) | Legacy, do not create new | CabinetDAO |

## Rule for new contracts

All new contracts use OperatorPrivilegesV2. Never use Ownable or onlyAdmin for new code.

Why: consistent gas, separation of powers, multisig-ready, emergency halt compatible.

## Ownable exceptions (4)

- ContentOwnershipRegistry (ERC721) - by design
- LandTitleNFT (ERC721) - by design
- LegacyMint (ERC721) - by design
- AntiCorruptionWhistleblowerVault - TO MIGRATE (governance, not NFT)

## Deploy checklist

1. cast call $OPERATOR_PRIVILEGES_V2 "isOperator(address)(bool)" $WALLET_ADDRESS --rpc-url $SEPOLIA_RPC
2. forge create src/X.sol:X --gas-limit 10000000 --broadcast --constructor-args ...
3. forge verify-contract <addr> src/X.sol:X --chain sepolia ...
