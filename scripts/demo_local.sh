#!/usr/bin/env bash
# One-command local demo: boot gnodev with premined test accounts,
# deploy both realms, run the full adversary suite, print the table.
#
#   scripts/demo_local.sh
#
# Everything here is local and free. For the Onyx testnet version see
# scripts/deploy.sh + adversary/run_adversary.sh with AV_REMOTE/AV_CHAINID
# set to the testnet (owner key needs faucet GNOT first).
set -uo pipefail
source "$(dirname "$0")/common.sh"

GNODEV_LOG="/tmp/agentvault-gnodev.log"
echo "Starting gnodev (log: $GNODEV_LOG)..."
cd "$REPO_DIR"
gnodev local -no-watch -no-web=false \
  -add-account "$OWNER_ADDR=1000000000ugnot" \
  -add-account "$AGENT_ADDR=100000000ugnot" \
  -add-account "$VENDOR_ADDR=1000000ugnot" \
  -add-account "$ATTACKER_ADDR=1000000ugnot" \
  > "$GNODEV_LOG" 2>&1 &
GNODEV_PID=$!
trap 'kill $GNODEV_PID 2>/dev/null || true' EXIT

for i in $(seq 1 60); do
  if curl -s --max-time 5 "$AV_REMOTE/status" | grep -q latest_block_height; then
    echo "gnodev up (height $(current_height))"
    break
  fi
  sleep 2
  if [ "$i" = 60 ]; then echo "gnodev failed to start; see $GNODEV_LOG"; tail -30 "$GNODEV_LOG"; exit 1; fi
done

echo "Owner balance: $(bank_balance "$OWNER_ADDR") ugnot"
"$REPO_DIR/scripts/deploy.sh" || {
  echo "addpkg deploy failed on gnodev; falling back to gnodev-loaded dev paths"
  export AV_VAULT_PATH="gno.land/r/dev/agentvault"
  export AV_NAIVE_PATH="gno.land/r/dev/naivevault"
  source "$(dirname "$0")/common.sh"
}
"$REPO_DIR/adversary/run_adversary.sh"

echo
echo "Realm render (guarded vault):"
qeval "$VAULT_PATH" 'Render("")' | head -60
echo
echo "Demo complete. gnodev still running at http://127.0.0.1:8888 until this script exits."
