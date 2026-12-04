# TaxAwareTreasuryRouter — Sepolia Deployment Notes (Verified)

- **Network:** Ethereum Sepolia (`chainId: 11155111`)
- **Contract Address:** `0x8a251f94D05Bf2E2B1ADc996237C9EEbB6054A3a`
- **Deployment Tx Hash:** `0xb34f5dfbf2a646aa220cd3a32e025c043f74a486f7913722c5ff0047dbde7cbe`
- **Deployer / Initial Admin & Vaults:** `0x6bDf6D887038AB97957c2f57d05eDd0eb338589A`
- **Verification:** Etherscan (`Pass - Verified`) & Sourcify (`Exact Match`)
- **Explorer:** https://sepolia.etherscan.io/address/0x8a251f94d05bf2e2b1adc996237c9eebb6054a3a

## Operational Next Steps
1. Call `updateVaults(taxReserveVault, opsBudgetVault, corporateTreasury)` to split the three buckets into separate multisig/entity wallets before routing production stablecoin flows.
2. Emit `RevenueRouted` and `AuditablePayout` events into the off-chain accounting ledger for quarterly/monthly tax reconciliation.
