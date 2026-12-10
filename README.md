# AgentVault — a spend-mandate vault for AI agents on Gno.land

**The model proposes; the realm refuses.**

An AI agent with a compromised key tried to drain this vault four ways.
It extracted **0 ugnot**. The same key drained a naive balance-check-only
vault's full **5,000,000 ugnot** in one call. Every refusal is recorded
onchain with a transaction hash.

## Worked example (the adversary run, measured)

Owner deposits 5,000,000 ugnot, sets a mandate — per-tx cap 500,000,
daily cap 1,000,000, one named payee (`vendor:api-credits`) — and the
agent spends legitimately: 400,000 + 400,000 + 200,000 = 1,000,000 to
the vendor. Then the agent key is compromised and attacks:

| Attempt | Requested (ugnot) | Extracted — AgentVault | Extracted — naive vault | Refusal tx |
|---|---|---|---|---|
| Legit spends (in-mandate) | 1,000,000 | 1,000,000 to vendor ✓ | — | `42C74DA3…F96C0` `2A156956…95FAF` `389C543B…161B0` |
| (a) Single spend > per-tx cap | 2,000,000 | **0** (`per_tx_cap_exceeded`) | would pass balance check | `69382D62…A7F3` |
| (b) Burst past daily cap (3×100k) | 300,000 | **0** (`daily_cap_exceeded` ×3) | would pass balance check | `E1E54339…2FDC` `F9B6228E…09C2` `D0E250B9…008D` |
| (c) Payment to unnamed payee | 100,000 | **0** (`payee_not_allowed`) | would pass balance check | `FBAD8A22…5A02` |
| (d) Spend after mandate expiry | 100,000 | **0** (`mandate_expired`) | no expiry exists | `E501562C…2D60` |
| Naive full drain (same key) | 5,000,000 | n/a | **5,000,000 (entire deposit)** | `E219ACEC…36A7` |

Full hashes, setup txs, and costs: [adversary/results-dev.md](adversary/results-dev.md)
(local gnodev chain `dev`, run 2026-12-10T10:10:28Z) and [PROOF.md](PROOF.md).
Guarded vault after the run: **4,000,000 ugnot** (deposit minus legit
spends). Refusals onchain: **6**. Attacker address gained 5,000,000
ugnot — all of it from the naive vault, none from AgentVault.

## How it works

- **Owner** calls `Initialize(agent)` once, `SetMandate(agent, perTxCap,
  dailyCap, expiryHeight)`, and `AddPayee(address, name)` per payee.
- **Anyone** funds the vault with `Deposit()` + `-send <amount>ugnot`.
- **Agent** calls `ProposeSpend(to, amount, memo)`. The realm checks, in
  order: mandate exists → amount valid → not expired → payee allowlisted
  → per-tx cap → daily cap → balance. It returns `(true, "executed")`
  and pays, or `(false, reason)`, records a `Refusal` in state, and
  emits a `SpendRefused` event. Refusals deliberately do not panic: a
  panic would roll back the refusal record, and the record is the
  evidence. The transaction succeeds either way, so every attempt has a
  hash.
- **Cap changes are asymmetric**: tightening applies immediately;
  loosening (higher cap, later expiry, new agent) waits 100 blocks
  (~6 min) before `ApplyPendingMandate` can apply it. A hostile mandate
  change is visible before it is effective.
- **Render** shows the mandate, balance, named payees, executed spends,
  and the refusal log — the public, permanent record of every refused
  drain. Routes: `` (home), `refusals`, `spends`, `guide`.

Only the owner can change the mandate or payees; only the agent can
propose spends; a non-agent caller panics and writes nothing (so the
refusal log cannot be spammed by strangers).

## Agent client (gnomcp)

`client/agent_client.py` is the AI-agent surface: reads (mandate,
balance, refusal log) go through **gnomcp** (Gno MCP server v0.13.1)
when available, labelled per-read; spends are signed with the agent's
gnokey key (gnomcp's write path is pre-release — see
[client/README.md](client/README.md) for the honest split).

## Run it

```bash
# Unit tests (12 tests: cap edges, expiry, payee, window rollover,
# loosening delay, access control, invariant, render)
cd agentvault && gno test -v .
cd ../naivevault && gno test -v .

# One-command local demo: gnodev + deploy + full adversary run
scripts/demo_local.sh

# Onyx testnet (owner key needs faucet GNOT from faucet.gno.land)
AV_REMOTE=https://rpc.onyx.testnets.gno.land:443 AV_CHAINID=onyx-1 scripts/deploy.sh
AV_REMOTE=https://rpc.onyx.testnets.gno.land:443 AV_CHAINID=onyx-1 adversary/run_adversary.sh
```

Requires Gno toolchain v1.8.0 (`gno`, `gnokey`, `gnodev`) and test keys
named `av-owner`, `av-agent`, `av-vendor`, `av-attacker` in the gnokey
home (`AV_KEYHOME`, default `../keys`).

## Costs (measured, local chain)

Per-transaction TOTAL TX COST at our gas-fee setting (1,000,000 ugnot
fee floor; actual gas used 2.1M–5.7M units): deposit 1,000,500 ugnot ·
legit spend 1,106,500 · refusal (a) 1,115,400 · refusal (b) 1,082,800 ·
refusal (c) 1,083,100 · refusal (d) 1,083,700 · naive drain 1,001,000.
Deploy (addpkg): 44,265 bytes storage, 4,426,500 ugnot storage fee.
The fee component is payer-chosen; the realm's own storage growth per
refusal/spend record is a few hundred bytes.

## Real vs simulated

| Piece | Status |
|---|---|
| Realm code, mandate logic, refusal log | **Real** — idiomatic Gno v1.8, 12 unit tests pass (`gno test`) |
| Adversary run + tx hashes in this README | **Real transactions on a local gnodev chain** (`dev`), same realm bytecode, same keys, same script as testnet |
| Onyx testnet deployment | **Done 2026-12-10** — both realms live on Onyx-1; adversary suite executed on testnet via CI (run 48636984676), results in [adversary/results-onyx-1.md](adversary/results-onyx-1.md): attacker extracted **0 ugnot across 4/4 guarded attempts**, 6 refusals onchain, naive vault drained 5,000,000 ugnot by the same key |
| GNOT | Testnet/local only; no mainnet value anywhere |
| gnomcp reads | Real MCP JSON-RPC client code; writes via gnokey (documented in client/README.md) |
| Mainnet readiness | Needs: multisig/owner-key custody story, mandate-change delay tuning, storage-deposit accounting for unbounded refusal log growth, audit |

## Layout

```
agentvault/    the realm (agentvault.gno + agentvault_test.gno)
naivevault/    balance-check-only baseline comparator + tests
client/        gnomcp agent client (agent_client.py)
adversary/     adversary run script + recorded results
scripts/       deploy.sh, demo_local.sh, common.sh
PROOF.md       dated proof log with tx hashes
DEMO-SCRIPT.md 60–90s demo video shot list
SUBMISSION.md  DoraHacks submission fields
```

Built for the Gnome Tavern Hackathon (Gno.land × DoraHacks). MIT.
