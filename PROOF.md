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

## 3. Onyx testnet — DONE 2026-12-10

Completed 2026-12-10: owner + agent faucet-funded (100 GNOT each);
both realms deployed to Onyx-1; adversary suite executed on testnet
via GitHub Actions (run
[48636984676](https://github.com/georgeonweb3/agentvault/actions/runs/48636984676),
2026-12-10T20:14:47Z). Full results with tx hashes:
[adversary/results-onyx-1.md](adversary/results-onyx-1.md).

Headline: attacker extracted **0 ugnot across 4/4 guarded attempts**;
legitimate spends extracted 1,000,000 ugnot to the named vendor; the
same key drained the naive vault's full 5,000,000 ugnot. Guarded end
balance 4,000,000 ugnot, naive 0, 6 refusals recorded onchain.

Realm links:
`https://onyx.testnets.gno.land/r/g16d9j0vduyz9hw2at0gagn8xk80f64lj88q5qly/agentvault`
and `…/naivevault`.

Historical note (how it was unblocked): the build shell could not
reach the Onyx RPC (egress proxy stall) and the faucet is
hCaptcha-gated, so funding + execution ran through a browser session
and GitHub Actions. Six CI runs were needed: gnokey stdin order, a
missing exec bit, a silent step failure, a non-idempotent deploy, and
two Onyx RPC timeouts — each fixed in the workflow/scripts (commits
aaefca1, 17ca1b2, d8a93d7, 890857b, 84c2c50, ec24e9d). Kill criterion
(deployed + adversary recorded by Dec 16) met on Dec 10.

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
