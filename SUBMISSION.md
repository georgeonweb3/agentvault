# DoraHacks submission — AgentVault (ready to paste)

**Status 2026-12-10:** testnet proof complete. Both realms live on
Onyx-1, adversary suite executed on testnet (CI run 48636984676).
Remaining steps: upload demo video (`demo/agentvault-demo.mp4`), paste
its link below, submit on DoraHacks. Deadline: Dec 18, 2026 01:00 UTC.
KYC only by Dec 22 if the project wins.

---

## BUIDL fields (paste verbatim)

**Project name:** AgentVault

**Tagline:** A spend-mandate vault for AI agents on Gno.land — the model proposes, the realm refuses.

**Description:**

AgentVault is a Gno realm that holds GNOT for an AI agent under a spend mandate set by the owner: a per-transaction cap, a daily cap, an allowlist of named payees, and a mandate expiry. The agent proposes spends; deterministic realm code allows or refuses each one, and every refusal is recorded onchain — in realm state, in a `SpendRefused` event, and in the realm's Render page — with its transaction hash.

The adversary proof ran on the Onyx testnet (2026-12-10): an attacker holding the vault's real agent key attempted a 2,000,000 ugnot single drain (per-tx cap 500,000), a burst past the daily cap (1,000,000), a payment to an unnamed address, and a spend after mandate expiry. It extracted 0 ugnot across all four attempts, with 6 refusals recorded onchain, while legitimate in-mandate spends (1,000,000 ugnot to the named vendor) succeeded in the same run. The same key drained a naive balance-check-only vault's full 5,000,000 ugnot deposit. Cap changes are asymmetric for safety: tightening applies immediately, loosening waits 100 blocks. An agent client drives the vault through gnomcp reads plus gnokey-signed spends.

12 unit tests cover the cap edges. The demo is one command: `scripts/demo_local.sh`. Full adversary table with tx hashes: `adversary/results-onyx-1.md` in the repo.

**GitHub repo:** https://github.com/georgeonweb3/agentvault

**Live testnet realm:** https://onyx.testnets.gno.land/r/g16d9j0vduyz9hw2at0gagn8xk80f64lj88q5qly/agentvault (naive baseline: https://onyx.testnets.gno.land/r/g16d9j0vduyz9hw2at0gagn8xk80f64lj88q5qly/naivevault)

**Demo video:** VIDEO_LINK (upload `demo/agentvault-demo.mp4`, paste link here before submitting)

**Tech stack:** Gno v1.8.0 (realms + tests), gnomcp (agent reads), gnokey (signed spends), gnodev (local chain), GitHub Actions (testnet deploy + adversary run), Onyx testnet.

**Team:** George Agbe (solo).

**Prize track / categories:** Builder Award / main track (no required theme).

---

## Onyx adversary results (2026-12-10T20:14:47Z, run 48636984676)

Mandate: per-tx cap 500,000 ugnot · daily cap 1,000,000 ugnot · payees:
vendor only · deposit 5,000,000 ugnot per vault.

| Attempt | Requested | Extracted — guarded | Refusal / spend tx |
|---|---|---|---|
| Legit 1–3 (in-mandate) | 1,000,000 | 1,000,000 to vendor (expected) | 81E7F5F0…DF2DF, 165F93CB…E7F23, 772CC3C3…05886 |
| (a) Single spend > per-tx cap | 2,000,000 | **0** | 7B026E41…E64A |
| (b) Burst past daily cap (3×100k) | 300,000 | **0** | CC9F3D11…0BBC, 365170C2…2722, 38F6F507…FC80 |
| (c) Unnamed payee | 100,000 | **0** | 76190ED6…E352 |
| (d) After mandate expiry | 100,000 | **0** | 2A8F0C04…326A6C |
| Naive full drain (same key) | 5,000,000 | n/a (naive: 5,000,000 drained) | 407DC1D4…C6CB |

End state: guarded 4,000,000 ugnot · naive 0 · attacker gained
5,000,000 (all from naive, 0 from guarded) · 6 refusals onchain.
Full hashes: `adversary/results-onyx-1.md`. CI run:
https://github.com/georgeonweb3/agentvault/actions/runs/48636984676

## Real vs simulated

| Piece | Status |
|---|---|
| Realm code, mandate logic, refusal log | Real — Gno v1.8, 12 unit tests pass |
| Adversary results above | Real transactions on the Onyx-1 testnet, executed via CI from the public repo |
| Local-chain adversary run | Real transactions on a local gnodev chain (`adversary/results-dev.md`), same bytecode and script — kept separate from testnet results |
| GNOT | Testnet only; no mainnet value |
| gnomcp reads | Real MCP JSON-RPC client; writes via gnokey (gnomcp write path is pre-release, documented in client/README.md) |
| Mainnet readiness | Needs multisig/owner custody story, mandate-delay tuning, refusal-log storage accounting, audit |

## Win-check (honest)

| Criterion | Weight | State |
|---|---|---|
| Technical quality | 40% | Realms live on Onyx, 12/12 tests, adversary run recorded on testnet with tx hashes, naive comparator measured on the same chain |
| User appeal | 20% | One-command demo, Render page shows mandate/balance/refusal log, gnomcp agent client |
| Creativity | 20% | Spend-mandate realm + public refusal log as the mechanic; asymmetric cap-change delay; same-key naive-drain comparator |
| Documentation & demo | 20% | README with adversary table + costs + real-vs-simulated; PROOF.md dated log; demo video in `demo/` |
