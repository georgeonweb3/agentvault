# DoraHacks submission — AgentVault (pre-written fields)

**Exact remaining step:** George (or parent agent via George's signed-in
browser session) opens the Gnome Tavern hackathon on DoraHacks, clicks
Submit/BUIDL, and pastes the fields below. Before submitting, complete
the two testnet steps in PROOF.md §3 (faucet funding + workflow
dispatch) and replace the two `PENDING` values. Deadline: Dec 18, 2026
01:00 UTC. KYC is needed only by Dec 22 if the project wins — do not
start KYC now.

---

**Project name:** AgentVault

**Tagline:** A spend-mandate vault for AI agents on Gno.land — the model
proposes, the realm refuses.

**Description:**

AgentVault is a Gno realm that holds GNOT for an AI agent under a
spend mandate set by the owner: a per-transaction cap, a daily cap, an
allowlist of named payees, and a mandate expiry. The agent proposes
spends; deterministic realm code allows or refuses each one, and every
refusal is recorded onchain — in realm state, in a `SpendRefused`
event, and in the realm's Render page — with its transaction hash.

In the recorded adversary run, an attacker holding the vault's real
agent key attempted a 2,000,000 ugnot single drain (per-tx cap), a
burst past the daily cap, a payment to an unnamed address, and a spend
after mandate expiry. It extracted 0 ugnot across all four attempts,
while legitimate in-mandate spends (1,000,000 ugnot to the named
vendor) succeeded in the same run. The same key drained a naive
balance-check-only vault's full 5,000,000 ugnot deposit. Cap changes
are asymmetric for safety: tightening applies immediately, loosening
waits 100 blocks. An agent client drives the vault through gnomcp
reads plus gnokey-signed spends.

12 unit tests cover the cap edges. The demo is one command:
`scripts/demo_local.sh`.

**GitHub repo:** PENDING — push this directory to
`github.com/georgeonweb3/agentvault` (public) and paste the URL.

**Live testnet realm:** PENDING — after PROOF.md §3 steps:
`https://onyx.testnets.gno.land/r/g16d9j0vduyz9hw2at0gagn8xk80f64lj88q5qly/agentvault`
(naive baseline at `…/naivevault`).

**Demo video:** record from DEMO-SCRIPT.md (60–90s, opens on the drain
attempt failing); upload and paste link.

**Tech stack:** Gno (v1.8.0), gnomcp, gnokey, gnodev; Onyx testnet.

**Team:** George Agbe (solo).

**Prize track / categories:** Builder Award / main track (no required
theme).

---

## Win-check (honest, at pre-submission state)

| Criterion | Weight | State |
|---|---|---|
| Technical quality | 40% | Realm + tests green (12/12), adversary run recorded with tx hashes on local chain; testnet deploy pre-staged, blocked only on faucet captcha + egress (PROOF.md §3). Full marks need the Onyx links live. |
| User appeal | 20% | One-command demo (`scripts/demo_local.sh`), Render page shows mandate/balance/refusal log, agent client with gnomcp reads. |
| Creativity | 20% | Spend-mandate realm + public refusal log as the mechanic; asymmetric cap-change delay; naive-baseline comparator measured on the same chain. |
| Documentation & demo | 20% | README opens with worked example + adversary table + costs + real-vs-simulated; PROOF.md dated log; DEMO-SCRIPT.md shot list. Video still to record. |
