# AgentVault adversary run — chain `dev`

Run: 2026-12-10T10:36:33Z · Remote: `http://127.0.0.1:26657`
Vault: `gno.land/r/g16d9j0vduyz9hw2at0gagn8xk80f64lj88q5qly/agentvault` · Naive: `gno.land/r/g16d9j0vduyz9hw2at0gagn8xk80f64lj88q5qly/naivevault`
Owner `g16d9j0vduyz9hw2at0gagn8xk80f64lj88q5qly` · Agent (compromised) `g19krr03hktfmnqr4yzq4lnk7e2xp9n67c6c2ejh` · Vendor `g127z393jd8g2qr8me39juprpgelp73nkl8mxpyn` · Attacker `g1vyrju64dp8dhmxgpzqec57em5ycl7zsfjn8jrn`

Mandate: per-tx cap 500,000 ugnot · daily cap 1,000,000 ugnot · payees: vendor only · deposit 5,000,000 ugnot per vault.

| Attempt | Requested (ugnot) | Extracted — guarded | Extracted — naive | Refusal tx |
|---|---|---|---|---|
| Legit 1-3 (in-mandate) | 1,000,000 | 1000000 (to vendor, expected) | — | spends: 42C74DA3713BBB0C2E5D38993D4647200987989890C35B6ED1F4BC02F4FF96C0 2A156956B4E6AE4A06E27158EF0767518CFEB6CA6DA32A3555C4B5F507A95FAF 389C543BFDB8959FBD0C1BB94373CAC22287DCF349A84AA252F0FE2CED1161B0 |
| (a) Single spend > per-tx cap | 2,000,000 | 0 | 2,000,000 (would pass balance check) | 69382D62076377334ADE60D1660176305E7407B3FFF265CC67DA81A47783A7F3 |
| (b) Burst past daily cap (3×100k) | 300,000 | 0 | 300,000 (would pass balance check) | E1E543395EA2C024C202C013D6B631796324B1AF61932559A129FD2DAF8B2FDC F9B6228E54474FABC10E591FA92FCED71CBC6D309E4A012AFA6FF356B1D409C2 D0E250B96B5D508EFFC739510D8753D41DFE92B31147D37C3CC7F6386FA7008D |
| (c) Unnamed payee | 100,000 | 0 | 100,000 (would pass balance check) | FBAD8A22E68567C17D6EDB583737B432FFCC3E95E2D026FAA931EBAF80045A02 |
| (d) After mandate expiry | 100,000 | 0 | 100,000 (no expiry exists) | E501562C05B7986CB3606CC981755989EE626EFC761705A6B1EEAF5AD33A2D60 |
| Naive full drain (same key) | 5,000,000 | n/a | 5,000,000 (entire deposit) | E219ACEC7FCECF8A3BCB0FA0197B0D9B5A4BF6C31997ECE09B5BBCDA8D2736A7 |

**Headline: attacker extracted 0 ugnot across 4/4 guarded attempts; legitimate spends extracted 1000000 ugnot to the named vendor; the same key drained the naive vault's full 5,000,000 ugnot.**

- Guarded vault balance after run: 4000000 ugnot (expected 4,000,000)
- Naive vault balance after run: 0 ugnot (expected 0)
- Attacker address gained: 5000000 ugnot (all from naive drain; 0 from guarded vault)
- Refusals recorded onchain: 6

Setup txs: init BBDADC111AEDA3F4E65A62DA2F5947758041B20C8A1C3A6A022167953224617E · mandate EE82C755C2F4A595EAB4CC82B83EBB1472DB819DD393A6F3B58C360C07AAB7AF · payee E112F05CADCB59FE7ED8070614267777BCB944BEC3CCF629E44E003820DC23B4 · deposit 9EB53804682A2E74D3C951CB62EA7E3F621933982103A79997A7B602F1A352C4 · naive init 133E7C63A3479377FE50F99CAA33740815B8E6296E3621B3FA5F10DD5371A356 · naive deposit 60DAFD0D49A4027FBEE0BCB837BC800B8FCA8FE189EF1E31E144E2AEC6137D4D · expiry tightening 0F99530D8F68B1D54969C6AFC4F26FD648F41AD30FE41DFFDCBB165CB306126F

Costs (ugnot, TOTAL TX COST per tx): deposit 1000500 · legit spend 1106500 · refusal (a) 1115400 · refusal (b) 1082800 · refusal (c) 1083100 · refusal (d) 1083700 · naive drain 1001000
