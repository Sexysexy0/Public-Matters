#!/usr/bin/env node
import { execSync } from "node:child_process";
import fs from "node:fs";

const CONTRACT = "0x8a251f94D05Bf2E2B1ADc996237C9EEbB6054A3a";
const RPC = process.env.SEPOLIA_RPC || process.env.SEPOLIA_RPC_URL || process.env.ETH_SEPOLIA_RPC || "sepolia";
const FROM_BLOCK = process.env.FROM_BLOCK || "12268800";
const OUT_FILE = process.env.OUT_FILE || "logs/tax_ledger_sepolia.csv";

function fetchLogs(sig) {
  try {
    const cmd = `cast logs --json --from-block ${FROM_BLOCK} --address ${CONTRACT} "${sig}" --rpc-url "${RPC}"`;
    return JSON.parse(execSync(cmd, { encoding: "utf8" }));
  } catch {
    return [];
  }
}

function decodeWords(hexData) {
  const clean = hexData.startsWith("0x") ? hexData.slice(2) : hexData;
  const words = [];
  for (let i = 0; i < clean.length; i += 64) {
    words.push(clean.slice(i, i + 64));
  }
  return words;
}

const revSig = "RevenueRouted(uint256,address,uint256,uint256,uint256,uint256,bool,bytes32)";
const paySig = "AuditablePayout(address,address,uint256,uint256,bytes32,string)";

const rows = [
  [
    "BlockNumber",
    "TxHash",
    "EventType",
    "SettlementOrCategory",
    "CounterpartyOrToken",
    "GrossAmount_Raw",
    "VAT_12Pct_CarvedOut",
    "Withholding_TaxReserved",
    "NetTreasuryOrPayout",
    "Jurisdiction_TaxClass",
    "OffChain_ReferenceOrInvoiceHash"
  ].join(",")
];

for (const log of fetchLogs(revSig)) {
  const w = decodeWords(log.data);
  const settlementId = BigInt("0x" + log.topics[1].slice(2)).toString();
  const payer = "0x" + log.topics[2].slice(26);
  const gross = BigInt("0x" + w[0]).toString();
  const vat = BigInt("0x" + w[1]).toString();
  const taxRes = BigInt("0x" + w[2]).toString();
  const netTreas = BigInt("0x" + w[3]).toString();
  const isDomPH = BigInt("0x" + w[4]) === 1n;
  const refHash = "0x" + w[5];

  rows.push([
    parseInt(log.blockNumber, 16),
    log.transactionHash,
    "REVENUE_ROUTED",
    `SETTLEMENT_${settlementId}`,
    payer,
    gross,
    vat,
    taxRes,
    netTreas,
    isDomPH ? "DOMESTIC_PH_12PCT_VAT" : "FOREIGN_EXPORT_0PCT_VAT",
    refHash
  ].join(","));
}

for (const log of fetchLogs(paySig)) {
  const w = decodeWords(log.data);
  const recipient = "0x" + log.topics[1].slice(26);
  const token = "0x" + log.topics[2].slice(26);
  const netAmt = BigInt("0x" + w[0]).toString();
  const taxWithheld = BigInt("0x" + w[1]).toString();
  const gross = (BigInt(netAmt) + BigInt(taxWithheld)).toString();
  const invHash = "0x" + w[2];
  const strLen = Number(BigInt("0x" + w[4]));
  const strHex = w.slice(5).join("").slice(0, strLen * 2);
  const category = Buffer.from(strHex, "hex").toString("utf8") || "PAYOUT";

  rows.push([
    parseInt(log.blockNumber, 16),
    log.transactionHash,
    "AUDITABLE_PAYOUT",
    category,
    `${recipient}|${token}`,
    gross,
    "0",
    taxWithheld,
    netAmt,
    "WITHHOLDING_ISOLATED",
    invHash
  ].join(","));
}

fs.writeFileSync(OUT_FILE, rows.join("\n") + "\n");
console.log(`Exported ${rows.length - 1} records to ${OUT_FILE}`);
