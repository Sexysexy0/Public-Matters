#!/usr/bin/env node
import { execSync } from "node:child_process";
import fs from "node:fs";

const CONTRACT = "0x8a251f94D05Bf2E2B1ADc996237C9EEbB6054A3a";
const RPC = process.env.SEPOLIA_RPC || process.env.SEPOLIA_RPC_URL || process.env.ETH_SEPOLIA_RPC || "sepolia";
const FROM_BLOCK = process.env.FROM_BLOCK || "12268800";
const OUT_FILE = process.env.OUT_FILE || "logs/tax_ledger_sepolia.csv";

const decimalCache = new Map();

function getDecimals(token) {
  if (!token || !token.startsWith("0x")) return 6;
  const key = token.toLowerCase();
  if (decimalCache.has(key)) return decimalCache.get(key);
  try {
    const res = execSync(`cast call ${token} "decimals()(uint8)" --rpc-url "${RPC}"`, { encoding: "utf8" }).trim();
    const dec = Number(res);
    if (!Number.isNaN(dec) && dec >= 0 && dec <= 36) {
      decimalCache.set(key, dec);
      return dec;
    }
  } catch {}
  decimalCache.set(key, 6);
  return 6;
}

function fmtUnits(rawBigInt, decimals = 6) {
  const base = 10n ** BigInt(decimals);
  const whole = rawBigInt / base;
  const frac = (rawBigInt % base).toString().padStart(decimals, "0");
  return `${whole}.${frac.slice(0, 2)}`;
}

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
    "GrossAmount",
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
  const gross = BigInt("0x" + w[0]);
  const vat = BigInt("0x" + w[1]);
  const taxRes = BigInt("0x" + w[2]);
  const netTreas = BigInt("0x" + w[3]);
  const isDomPH = BigInt("0x" + w[4]) === 1n;
  const refHash = "0x" + w[5];

  rows.push([
    parseInt(log.blockNumber, 16),
    log.transactionHash,
    "REVENUE_ROUTED",
    `SETTLEMENT_${settlementId}`,
    payer,
    fmtUnits(gross, 6),
    fmtUnits(vat, 6),
    fmtUnits(taxRes, 6),
    fmtUnits(netTreas, 6),
    isDomPH ? "DOMESTIC_PH_12PCT_VAT" : "FOREIGN_EXPORT_0PCT_VAT",
    refHash
  ].join(","));
}

for (const log of fetchLogs(paySig)) {
  const w = decodeWords(log.data);
  const recipient = "0x" + log.topics[1].slice(26);
  const token = "0x" + log.topics[2].slice(26);
  const dec = Number(process.env.TOKEN_DECIMALS || "6");
  const netAmt = BigInt("0x" + w[0]);
  const taxWithheld = BigInt("0x" + w[1]);
  const gross = netAmt + taxWithheld;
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
    fmtUnits(gross, dec),
    "0.00",
    fmtUnits(taxWithheld, dec),
    fmtUnits(netAmt, dec),
    "WITHHOLDING_ISOLATED",
    invHash
  ].join(","));
}

fs.writeFileSync(OUT_FILE, rows.join("\n") + "\n");
console.log(`Exported ${rows.length - 1} records to ${OUT_FILE}`);
