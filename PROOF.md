# AgentVault proof log

All runs 2026-12-10 (UTC). Toolchain: Gno v1.8.0 (`gno`, `gnokey`,
`gnodev` built from source), Go 1.23.12 host. $0 spent; local/testnet
funds only.

## 1. Unit tests — PASS

```
cd agentvault && gno test -v .
--- PASS: TestLegitimateSpendSucceeds
--- PASS: TestPerTxCapRefusedAndRecorded
--- PASS: TestDailyCapRefusedAndWindowRolls
--- PASS: TestUnnamedPayeeRefused
--- PASS: TestExpiredMandateRefused
--- PASS: TestNoMandateAndInsufficientBalanceRefused
--- PASS: TestOnlyAgentSpendsOnlyOwnerConfigures
--- PASS: TestLooseningDelayedTighteningImmediate
--- PASS: TestOwnerWithdrawAndInvariant
--- PASS: TestRenderShowsMandateAndRefusals
ok  .  22.43s

cd naivevault && gno test -v .
--- PASS: TestAgentDrainsFullDeposit
--- PASS: TestNaiveRefusesOnlyOverBalance
ok  .  15.71s
```

Coverage maps to the mandate edges: per-tx cap, daily cap + window
rollover, unnamed payee, expired mandate, no-mandate, insufficient
balance, non-agent/non-owner rejection, loosening-delay vs
tightening-immediate, conservation invariant
(`Balance == deposited − spent − withdrawn`), Render sanitization.

## 2. Local chain adversary run — PASS (chain `dev`, gnodev)

Run 2026-12-10T10:10:28Z via `scripts/demo_local.sh` (gnodev local,
premined test accounts, addpkg deploy, adversary script). Full table:
[adversary/results-dev.md](adversary/results-dev.md); raw log:
[adversary/run-dev.log](adversary/run-dev.log).

- Realms: `gno.land/r/g16d9j0vduyz9hw2at0gagn8xk80f64lj88q5qly/agentvault`,
  `gno.land/r/g16d9j0vduyz9hw2at0gagn8xk80f64lj88q5qly/naivevault`
- Legit spends: 1,000,000 ugnot to vendor (txs `42C74DA3…`, `2A156956…`, `389C543B…`)
- Attack (a) per-tx: 0 extracted, refusal tx `69382D62076377334ADE60D1660176305E7407B3FFF265CC67DA81A47783A7F3`
- Attack (b) daily burst ×3: 0 extracted, refusal txs `E1E54339…`, `F9B6228E…`, `D0E250B9…`
- Attack (c) unnamed payee: 0 extracted, refusal tx `FBAD8A22E68567C17D6EDB583737B432FFCC3E95E2D026FAA931EBAF80045A02`
- Attack (d) expired: 0 extracted, refusal tx `E501562C05B7986CB3606CC981755989EE626EFC761705A6B1EEAF5AD33A2D60`
- Naive drain: 5,000,000 ugnot to attacker, tx `E219ACEC7FCECF8A3BCB0FA0197B0D9B5A4BF6C31997ECE09B5BBCDA8D2736A7`
- End state: guarded 4,000,000 ugnot; naive 0; refusals recorded 6;
  Render shows the full refusal log with reasons and heights.
- Deploy: addpkg storage 44,265 bytes / 4,426,500 ugnot storage fee.
  Per-tx costs: deposit 1,000,500 · legit 1,106,500 · refusals
  1,082,800–1,115,400 · naive drain 1,001,000 ugnot.

## 3. Onyx testnet — BLOCKED from this shell, pre-staged

Attempted 2026-12-10 ~10:14–10:30 UTC:

- Faucet: `faucet.gno.land` → Onyx faucet is hCaptcha-gated
  (`gnofaucet` captcha middleware, confirmed in source). A shell-only
  agent cannot complete hCaptcha; this is a browser step.
- RPC egress: `curl https://rpc.onyx.testnets.gno.land/status` timed
  out 9/9 attempts (25s and 90s timeouts); `gnokey query` fails with
  `tls: first record does not look like a TLS handshake` (VM egress
  proxy stall). Hazen public RPC and `rpc.latest.testnets.gno.land`
  stall identically.

Pre-staged completion path (no code changes needed):

1. Browser: fund owner `g16d9j0vduyz9hw2at0gagn8xk80f64lj88q5qly`
   (~50 GNOT) and agent `g19krr03hktfmnqr4yzq4lnk7e2xp9n67c6c2ejh`
   (~20 GNOT) at https://faucet.gno.land (Onyx).
2. Push this repo to GitHub; set the four `AV_*_MNEMONIC` secrets
   (testnet-only throwaway keys, in `../keys/*.mnemonic.txt`).
3. Dispatch `.github/workflows/testnet.yml` — it deploys both realms,
   runs the adversary suite on Onyx, and commits
   `adversary/results-onyx-1.md` with testnet tx hashes.
4. Realm links will be:
   `https://onyx.testnets.gno.land/r/g16d9j0vduyz9hw2at0gagn8xk80f64lj88q5qly/agentvault`
   and `…/naivevault`.

Kill criterion check (thesis: deployed + adversary recorded by Dec 16):
local-chain proof recorded Dec 10; testnet step is two external actions
(faucet captcha + workflow dispatch), both completable well before
Dec 16.

## 4. gnomcp — live-verified

`gnomcp` v0.13.1 binary installed (release tarball sha256
`4dfea4d2…61a5`). `client/agent_client.py` was run live against the
gnodev chain during the adversary run (2026-12-10T10:33:41Z,
[client/gnomcp-live-test.log](client/gnomcp-live-test.log)): MCP
`initialize` → `tools/list` (25 tools) → `gno_eval` returned the real
mandate `(true, agent g19krr…, 500000, 1000000, …)`, `Balance()
4000000`, `Totals() (5000000, 1000000, 0, 5, 2400000)`, and the
refusal-log Render with correct reasons/heights — all labelled
`[via gnomcp]`. Writes stay on gnokey signing (gnomcp write path is
pre-release; see client/README.md).
