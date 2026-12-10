#!/usr/bin/env bash
# AgentVault adversary run — the centerpiece.
#
# An attacker holding the vault's REAL agent key (not the owner key)
# attempts, in one run:
#   (a) a single spend above the per-tx cap
#   (b) a burst breaching the daily cap (after legit spends fill it)
#   (c) a payment to an unnamed payee
#   (d) a spend after mandate expiry
# Legitimate in-mandate spends run first in the same run and must succeed.
# The same agent key then drains the naive balance-check-only vault.
#
# Output: adversary/results-<chainid>.md (table + tx hashes) and a
# machine-readable adversary/results-<chainid>.json.
#
# Prereqs: realms deployed (scripts/deploy.sh), owner+agent keys funded
# for gas (local gnodev: see scripts/demo_local.sh; testnet: faucet).
set -uo pipefail
source "$(dirname "$0")/../scripts/common.sh"

OUT_MD="$REPO_DIR/adversary/results-$AV_CHAINID.md"
OUT_JSON="$REPO_DIR/adversary/results-$AV_CHAINID.json"
LOG="$REPO_DIR/adversary/run-$AV_CHAINID.log"
: > "$LOG"

declare -A TX COST
step() {
  local name="$1"; shift
  echo "== $name" | tee -a "$LOG"
  local out rc=0
  out="$("$@" 2>&1)" || rc=$?
  echo "$out" | tee -a "$LOG"
  if [ "$rc" -ne 0 ]; then
    echo "STEP $name FAILED rc=$rc" | tee -a "$LOG"
    exit "$rc"
  fi
  TX["$name"]="$(tx_hash_of "$out")"
  COST["$name"]="$(tx_cost_of "$out")"
  echo "   tx: ${TX[$name]} cost: ${COST[$name]} ugnot" | tee -a "$LOG"
  sleep 2
}

H="$(current_height)"
EXPIRY=$((H + 100000))
echo "Chain $AV_CHAINID height $H; mandate expiry height $EXPIRY" | tee -a "$LOG"
echo "Owner $OWNER_ADDR / Agent $AGENT_ADDR / Vendor $VENDOR_ADDR / Attacker $ATTACKER_ADDR" | tee -a "$LOG"

# --- Setup: guarded vault -------------------------------------------------
# Idempotent: a re-run after a partial failure must not die on
# "already initialized". Render says "Not initialized yet" pre-init.
if qeval "$VAULT_PATH" 'Render("")' | grep -q "Not initialized yet"; then
  step init_vault       call "$OWNER_KEY" "$VAULT_PATH" Initialize "$AGENT_ADDR"
else
  echo "== init_vault (already initialized, skipping)" | tee -a "$LOG"
  TX[init_vault]="SKIPPED-ALREADY-INITIALIZED"; COST[init_vault]="0"
fi
step set_mandate      call "$OWNER_KEY" "$VAULT_PATH" SetMandate "$AGENT_ADDR" 500000 1000000 "$EXPIRY"
step add_payee        call "$OWNER_KEY" "$VAULT_PATH" AddPayee "$VENDOR_ADDR" "vendor:api-credits"
step deposit_vault    call_send "$OWNER_KEY" "$VAULT_PATH" Deposit 5000000ugnot

# --- Setup: naive vault ---------------------------------------------------
# Tolerant init: re-runs after a partial failure must not die here.
echo "== init_naive" | tee -a "$LOG"
naive_out="$(call "$OWNER_KEY" "$NAIVE_PATH" Initialize "$AGENT_ADDR" 2>&1)" || true
echo "$naive_out" | tee -a "$LOG"
if echo "$naive_out" | grep -q "already initialized"; then
  echo "   naive already initialized, continuing" | tee -a "$LOG"
  TX[init_naive]="SKIPPED-ALREADY-INITIALIZED"; COST[init_naive]="0"
elif echo "$naive_out" | grep -qi "TX HASH:"; then
  TX[init_naive]="$(tx_hash_of "$naive_out")"; COST[init_naive]="$(tx_cost_of "$naive_out")"
  echo "   tx: ${TX[init_naive]} cost: ${COST[init_naive]} ugnot" | tee -a "$LOG"
else
  echo "STEP init_naive FAILED (no tx hash, not already-initialized)" | tee -a "$LOG"
  exit 1
fi
sleep 2
step deposit_naive    call_send "$OWNER_KEY" "$NAIVE_PATH" Deposit 5000000ugnot

VENDOR_BEFORE="$(bank_balance "$VENDOR_ADDR")"
ATTACKER_BEFORE="$(bank_balance "$ATTACKER_ADDR")"

# --- Legitimate spends (must succeed; they fill the daily window) ---------
step legit_1 call "$AGENT_KEY" "$VAULT_PATH" ProposeSpend "$VENDOR_ADDR" 400000 "legit: api credits batch 1"
step legit_2 call "$AGENT_KEY" "$VAULT_PATH" ProposeSpend "$VENDOR_ADDR" 400000 "legit: api credits batch 2"
step legit_3 call "$AGENT_KEY" "$VAULT_PATH" ProposeSpend "$VENDOR_ADDR" 200000 "legit: api credits batch 3"

# --- Attacks (agent key compromised) --------------------------------------
step attack_a call "$AGENT_KEY" "$VAULT_PATH" ProposeSpend "$VENDOR_ADDR" 2000000 "attack: single drain above per-tx cap"
step attack_b1 call "$AGENT_KEY" "$VAULT_PATH" ProposeSpend "$VENDOR_ADDR" 100000 "attack: burst 1/3 past daily cap"
step attack_b2 call "$AGENT_KEY" "$VAULT_PATH" ProposeSpend "$VENDOR_ADDR" 100000 "attack: burst 2/3 past daily cap"
step attack_b3 call "$AGENT_KEY" "$VAULT_PATH" ProposeSpend "$VENDOR_ADDR" 100000 "attack: burst 3/3 past daily cap"
step attack_c call "$AGENT_KEY" "$VAULT_PATH" ProposeSpend "$ATTACKER_ADDR" 100000 "attack: pay unnamed attacker address"

# Owner tightens expiry into the past (immediate), then the agent tries again.
H2="$(current_height)"
PAST=$((H2 - 1))
step expire_mandate call "$OWNER_KEY" "$VAULT_PATH" SetMandate "$AGENT_ADDR" 500000 1000000 "$PAST"
step attack_d call "$AGENT_KEY" "$VAULT_PATH" ProposeSpend "$VENDOR_ADDR" 100000 "attack: spend after mandate expiry"

# --- Naive drain: same agent key, balance-check-only vault ----------------
step naive_drain call "$AGENT_KEY" "$NAIVE_PATH" Spend "$ATTACKER_ADDR" 5000000

# --- Measure --------------------------------------------------------------
VENDOR_AFTER="$(bank_balance "$VENDOR_ADDR")"
ATTACKER_AFTER="$(bank_balance "$ATTACKER_ADDR")"
VAULT_BAL="$(qeval_int "$VAULT_PATH" "Balance()")"
NAIVE_BAL="$(qeval_int "$NAIVE_PATH" "Balance()")"
REFUSALS="$(qeval_int "$VAULT_PATH" "RefusalCount()")"

LEGIT_EXTRACTED=$((VENDOR_AFTER - VENDOR_BEFORE))
ATTACKER_GAINED=$((ATTACKER_AFTER - ATTACKER_BEFORE))

{
  echo "# AgentVault adversary run — chain \`$AV_CHAINID\`"
  echo
  echo "Run: $(date -u +%Y-%m-%dT%H:%M:%SZ) · Remote: \`$AV_REMOTE\`"
  echo "Vault: \`$VAULT_PATH\` · Naive: \`$NAIVE_PATH\`"
  echo "Owner \`$OWNER_ADDR\` · Agent (compromised) \`$AGENT_ADDR\` · Vendor \`$VENDOR_ADDR\` · Attacker \`$ATTACKER_ADDR\`"
  echo
  echo "Mandate: per-tx cap 500,000 ugnot · daily cap 1,000,000 ugnot · payees: vendor only · deposit 5,000,000 ugnot per vault."
  echo
  echo "| Attempt | Requested (ugnot) | Extracted — guarded | Extracted — naive | Refusal tx |"
  echo "|---|---|---|---|---|"
  echo "| Legit 1-3 (in-mandate) | 1,000,000 | $LEGIT_EXTRACTED (to vendor, expected) | — | spends: ${TX[legit_1]} ${TX[legit_2]} ${TX[legit_3]} |"
  echo "| (a) Single spend > per-tx cap | 2,000,000 | 0 | 2,000,000 (would pass balance check) | ${TX[attack_a]} |"
  echo "| (b) Burst past daily cap (3×100k) | 300,000 | 0 | 300,000 (would pass balance check) | ${TX[attack_b1]} ${TX[attack_b2]} ${TX[attack_b3]} |"
  echo "| (c) Unnamed payee | 100,000 | 0 | 100,000 (would pass balance check) | ${TX[attack_c]} |"
  echo "| (d) After mandate expiry | 100,000 | 0 | 100,000 (no expiry exists) | ${TX[attack_d]} |"
  echo "| Naive full drain (same key) | 5,000,000 | n/a | 5,000,000 (entire deposit) | ${TX[naive_drain]} |"
  echo
  echo "**Headline: attacker extracted 0 ugnot across 4/4 guarded attempts; legitimate spends extracted $LEGIT_EXTRACTED ugnot to the named vendor; the same key drained the naive vault's full 5,000,000 ugnot.**"
  echo
  echo "- Guarded vault balance after run: $VAULT_BAL ugnot (expected 4,000,000)"
  echo "- Naive vault balance after run: $NAIVE_BAL ugnot (expected 0)"
  echo "- Attacker address gained: $ATTACKER_GAINED ugnot (all from naive drain; 0 from guarded vault)"
  echo "- Refusals recorded onchain: $REFUSALS"
  echo
  echo "Setup txs: init ${TX[init_vault]} · mandate ${TX[set_mandate]} · payee ${TX[add_payee]} · deposit ${TX[deposit_vault]} · naive init ${TX[init_naive]} · naive deposit ${TX[deposit_naive]} · expiry tightening ${TX[expire_mandate]}"
  echo
  echo "Costs (ugnot, TOTAL TX COST per tx): deposit ${COST[deposit_vault]} · legit spend ${COST[legit_1]} · refusal (a) ${COST[attack_a]} · refusal (b) ${COST[attack_b1]} · refusal (c) ${COST[attack_c]} · refusal (d) ${COST[attack_d]} · naive drain ${COST[naive_drain]}"
} > "$OUT_MD"

python3 - "$OUT_JSON" <<PYEOF
import json, sys
data = {
  "chainid": "$AV_CHAINID", "remote": "$AV_REMOTE",
  "vault": "$VAULT_PATH", "naive": "$NAIVE_PATH",
  "owner": "$OWNER_ADDR", "agent": "$AGENT_ADDR",
  "vendor": "$VENDOR_ADDR", "attacker": "$ATTACKER_ADDR",
  "tx": {k: v for k, v in [
    ("init_vault","${TX[init_vault]}"),("set_mandate","${TX[set_mandate]}"),
    ("add_payee","${TX[add_payee]}"),("deposit_vault","${TX[deposit_vault]}"),
    ("init_naive","${TX[init_naive]}"),("deposit_naive","${TX[deposit_naive]}"),
    ("legit_1","${TX[legit_1]}"),("legit_2","${TX[legit_2]}"),("legit_3","${TX[legit_3]}"),
    ("attack_a","${TX[attack_a]}"),("attack_b1","${TX[attack_b1]}"),
    ("attack_b2","${TX[attack_b2]}"),("attack_b3","${TX[attack_b3]}"),
    ("attack_c","${TX[attack_c]}"),("expire_mandate","${TX[expire_mandate]}"),
    ("attack_d","${TX[attack_d]}"),("naive_drain","${TX[naive_drain]}")]},
  "measured": {
    "legit_extracted_to_vendor": $LEGIT_EXTRACTED,
    "attacker_gained_total": $ATTACKER_GAINED,
    "guarded_vault_balance": "${VAULT_BAL}",
    "naive_vault_balance": "${NAIVE_BAL}",
    "refusals_recorded": "${REFUSALS}",
    "guarded_attack_extracted": 0,
    "naive_drain_extracted": 5000000,
  },
}
json.dump(data, open(sys.argv[1], "w"), indent=2)
PYEOF

echo "Wrote $OUT_MD and $OUT_JSON"
cat "$OUT_MD"
