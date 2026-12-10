#!/usr/bin/env bash
# Shared configuration for AgentVault scripts.
# Override any of these via environment:
#   AV_REMOTE   RPC endpoint        (default: local gnodev)
#   AV_CHAINID  chain id            (default: dev; testnet: onyx-1)
#   AV_KEYHOME  gnokey home dir     (default: ../keys next to repo)
#   AV_PASS     key password        (test keys only; default agentvault-test)
set -euo pipefail

AV_REMOTE="${AV_REMOTE:-http://127.0.0.1:26657}"
AV_CHAINID="${AV_CHAINID:-dev}"
AV_PASS="${AV_PASS:-agentvault-test}"
AV_GAS_FEE="${AV_GAS_FEE:-1000000ugnot}"
AV_GAS_WANTED="${AV_GAS_WANTED:-10000000}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
AV_KEYHOME="${AV_KEYHOME:-$REPO_DIR/../keys}"

export GNOROOT="${GNOROOT:-$HOME/.gno/src}"
export PATH="$HOME/.gno/bin:$PATH"

OWNER_KEY="av-owner"
AGENT_KEY="av-agent"
VENDOR_KEY="av-vendor"
ATTACKER_KEY="av-attacker"

addr_of() {
  gnokey list -home "$AV_KEYHOME" 2>/dev/null \
    | grep " $1 " | sed -E 's/.*addr: (g1[a-z0-9]+).*/\1/'
}

OWNER_ADDR="$(addr_of "$OWNER_KEY")"
AGENT_ADDR="$(addr_of "$AGENT_KEY")"
VENDOR_ADDR="$(addr_of "$VENDOR_KEY")"
ATTACKER_ADDR="$(addr_of "$ATTACKER_KEY")"

VAULT_PATH="${AV_VAULT_PATH:-gno.land/r/$OWNER_ADDR/agentvault}"
NAIVE_PATH="${AV_NAIVE_PATH:-gno.land/r/$OWNER_ADDR/naivevault}"

# call <key> <pkgpath> <func> [args...]  (extra gnokey flags via AV_EXTRA)
call() {
  local key="$1" pkg="$2" func="$3"; shift 3
  local argflags=()
  local a
  for a in "$@"; do argflags+=(-args "$a"); done
  printf '%s\n' "$AV_PASS" | gnokey maketx call \
    -home "$AV_KEYHOME" -insecure-password-stdin \
    -pkgpath "$pkg" -func "$func" "${argflags[@]}" \
    -gas-fee "$AV_GAS_FEE" -gas-wanted "$AV_GAS_WANTED" \
    -broadcast -chainid "$AV_CHAINID" -remote "$AV_REMOTE" \
    ${AV_EXTRA:-} "$key"
}

# call_send <key> <pkgpath> <func> <send> [args...]
call_send() {
  local key="$1" pkg="$2" func="$3" send="$4"; shift 4
  AV_EXTRA="-send $send" call "$key" "$pkg" "$func" "$@"
}

# qeval <pkgpath> <expr>  — read-only realm query
qeval() {
  gnokey query vm/qeval -remote "$AV_REMOTE" \
    -data "$1.$2" 2>&1
}

# bank_balance <addr> — ugnot balance via ABCI bank query
bank_balance() {
  gnokey query "bank/balances/$1" -remote "$AV_REMOTE" 2>&1 \
    | grep -oE '[0-9]+ugnot' | head -1 | tr -d 'ugnot' || echo 0
}

# current_height — latest block height from RPC status
current_height() {
  curl -s --max-time 30 "$AV_REMOTE/status" \
    | python3 -c "import json,sys; print(json.load(sys.stdin)['result']['sync_info']['latest_block_height'])"
}

# tx_hash_of <gnokey-output> — extract tx hash (gnokey prints base64;
# convert to hex, the form explorers and RPC tx lookups use)
tx_hash_of() {
  local b64
  b64="$(echo "$1" | grep -i 'TX HASH:' | head -1 | awk '{print $NF}')"
  if [ -z "$b64" ]; then echo "UNKNOWN"; return; fi
  python3 -c "import base64,sys; print(base64.b64decode(sys.argv[1]).hex().upper())" "$b64" 2>/dev/null || echo "$b64"
}

# tx_cost_of <gnokey-output> — TOTAL TX COST in ugnot
tx_cost_of() {
  echo "$1" | grep -i 'TOTAL TX COST:' | head -1 | grep -oE '[0-9]+' | head -1 || echo "?"
}

# qeval_int <pkgpath> <expr> — integer result of a qeval (parses the data line)
qeval_int() {
  qeval "$1" "$2" | grep '^data:' | grep -oE '\(([0-9]+)' | head -1 | tr -d '('
}
