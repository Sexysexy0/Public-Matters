# Tax Segregation & VAT Routing Policy

- **Domestic PH Sales (`isDomesticPH = true`):** Carves out `12%` Output VAT into `taxReserveVault`.
- **Foreign Export Sales (`isDomesticPH = false`):** Applies `0%` VAT routing.
- **Deductible OpEx (`30%` default):** Isolates operating expenses into `opsBudgetVault`.
- **Auditable Payouts:** Requires an off-chain `invoiceHash` on all founder/contractor payouts.
