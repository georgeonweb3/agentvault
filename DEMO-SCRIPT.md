# AgentVault demo video — shot list (60–90s)

Open on the drain attempt failing. No logo intro, no talking head first.

| Time | Shot | On screen | Voiceover / caption |
|---|---|---|---|
| 0:00–0:08 | Terminal, agent key compromised | `agent_client.py propose <vendor> 2000000 "drain"` → `false, per_tx_cap_exceeded` | "This agent key is compromised. Watch it try to drain the vault." |
| 0:08–0:20 | Realm Render page | Refusal log row #1, balance still 5,000,000 ugnot | "The realm refused — and wrote the refusal onchain, permanently." |
| 0:20–0:35 | Terminal burst + unnamed payee | 3× `daily_cap_exceeded`, then `payee_not_allowed` | "Burst past the daily cap: refused. Pay an unnamed address: refused." |
| 0:35–0:48 | Legit spend succeeds | `propose <vendor> 400000 "api credits"` → `executed`; vendor balance +400,000 | "In-mandate spends still work. The agent is useful — just not dangerous." |
| 0:48–1:05 | Split screen: naive vault | Same key drains naive vault 5,000,000 → balance 0 | "Same key, balance-check-only vault: full drain. The mandate is the difference." |
| 1:05–1:25 | Adversary table (README) | 0 extracted 4/4, tx hashes, test output `ok` | "Zero extracted across four attacks. Twelve unit tests. Every refusal has a tx hash." |
| 1:25–1:30 | Realm link + repo | Onyx realm URL, GitHub repo | "AgentVault. The model proposes; the realm refuses." |

Recording notes:
- Record the terminal at a large font; run `scripts/demo_local.sh` (or the
  testnet adversary script) live rather than faking outputs.
- Keep the Render page shot on the refusal log, not the homepage hero.
- End card: realm path, repo URL, "Built for Gnome Tavern Hackathon".
