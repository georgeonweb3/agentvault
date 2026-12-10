#!/usr/bin/env bash
# Deploy AgentVault + NaiveVault realms.
#
# Usage:
#   scripts/deploy.sh                 # local gnodev (chainid dev)
#   AV_REMOTE=https://rpc.onyx.testnets.gno.land:443 AV_CHAINID=onyx-1 \
#     scripts/deploy.sh               # Onyx testnet (owner key needs faucet GNOT)
#
# addpkg uploads the package dir; the gnomod module path must match the
# -pkgpath, so we stage a copy with the module rewritten to the deploy
# path (r/<owner-address>/agentvault per Onyx convention).
set -euo pipefail
source "$(dirname "$0")/common.sh"

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT

deploy_one() {
  local name="$1" path="$2"
  # Pre-check: if the realm already answers queries, skip addpkg entirely
  # (a doomed addpkg still burns gas on PkgExistError).
  if qeval "$path" 'Render("")' 2>/dev/null | grep -q "data:"; then
    echo "== $path already deployed (query answered), skipping addpkg"
    return 0
  fi
  mkdir -p "$STAGE/$name"
  cp "$REPO_DIR/$name"/*.gno "$STAGE/$name/"
  printf 'module = "%s"\ngno = "0.9"\n' "$path" > "$STAGE/$name/gnomod.toml"
  echo "== addpkg $path (chain $AV_CHAINID, remote $AV_REMOTE)"
  # Idempotent: re-runs after a successful deploy must not die on
  # "package already exists" — the realm on chain is the same code.
  local out rc=0
  out="$(printf '%s\n' "$AV_PASS" | gnokey maketx addpkg \
    -home "$AV_KEYHOME" -insecure-password-stdin \
    -pkgpath "$path" -pkgdir "$STAGE/$name" \
    -gas-fee "$AV_GAS_FEE" -gas-wanted 120000000 \
    -broadcast -chainid "$AV_CHAINID" -remote "$AV_REMOTE" \
    "$OWNER_KEY" 2>&1)" || rc=$?
  echo "$out"
  if [ "$rc" -ne 0 ]; then
    if echo "$out" | grep -q "package already exists"; then
      echo "== $path already deployed, skipping addpkg"
      return 0
    fi
    echo "DEPLOY $path FAILED rc=$rc"
    return "$rc"
  fi
}

echo "Owner: $OWNER_ADDR"
echo "Owner balance: $(bank_balance "$OWNER_ADDR") ugnot"
deploy_one agentvault "$VAULT_PATH"
deploy_one naivevault "$NAIVE_PATH"
echo "Deployed:"
echo "  $VAULT_PATH"
echo "  $NAIVE_PATH"
