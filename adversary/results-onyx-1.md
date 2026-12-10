# AgentVault adversary run — chain `onyx-1`

Run: 2026-12-10T20:14:47Z · Remote: `https://rpc.onyx.testnets.gno.land:443`
Vault: `gno.land/r/g16d9j0vduyz9hw2at0gagn8xk80f64lj88q5qly/agentvault` · Naive: `gno.land/r/g16d9j0vduyz9hw2at0gagn8xk80f64lj88q5qly/naivevault`
Owner `g16d9j0vduyz9hw2at0gagn8xk80f64lj88q5qly` · Agent (compromised) `g19krr03hktfmnqr4yzq4lnk7e2xp9n67c6c2ejh` · Vendor `g127z393jd8g2qr8me39juprpgelp73nkl8mxpyn` · Attacker `g1vyrju64dp8dhmxgpzqec57em5ycl7zsfjn8jrn`

Mandate: per-tx cap 500,000 ugnot · daily cap 1,000,000 ugnot · payees: vendor only · deposit 5,000,000 ugnot per vault.

| Attempt | Requested (ugnot) | Extracted — guarded | Extracted — naive | Refusal tx |
|---|---|---|---|---|
| Legit 1-3 (in-mandate) | 1,000,000 | 1000000 (to vendor, expected) | — | spends: 81E7F5F077D9CBD342E288FC41A0411C10D1FF6EEBD4E92EF52CA2AD10FDD2DF 165F93CBB9BD66F5C04865B87215E0B7B67EE80BA4E386E1C9ADD7FCED6E7F23 772CC3C3F6035E7937C6A8DFE0C6706706761E7F9A2410124C9E37F3CCC05886 |
| (a) Single spend > per-tx cap | 2,000,000 | 0 | 2,000,000 (would pass balance check) | 7B026E417E1A92933D4EE52A3CA520A9361648C449C4AC1D205E2745869DE64A |
| (b) Burst past daily cap (3×100k) | 300,000 | 0 | 300,000 (would pass balance check) | CC9F3D115EAC0F09FD7C7188B414554B45FAAB09E832C44524DE8EBE6FC60BBC 365170C2F81C9112BE972DBF75F2BD2D7597BC5B4D78DCB1D778765DC26B2722 38F6F507CA57F31695FEED403F201762D0444640C40EE06A90E5935B99A6FC80 |
| (c) Unnamed payee | 100,000 | 0 | 100,000 (would pass balance check) | 76190ED6596E61AA9A0B86D5B529824B59AB5E5E780CF9A18A8D925C7800E352 |
| (d) After mandate expiry | 100,000 | 0 | 100,000 (no expiry exists) | 2A8F0C043D0B0BBDEC10CE0E498A7B680EBAB6F7C9A7223E07A8B9F003326A6C |
| Naive full drain (same key) | 5,000,000 | n/a | 5,000,000 (entire deposit) | 407DC1D42A757DC8784DA94E634C7614DD85778ABD3942AC311792FBC929C6CB |

**Headline: attacker extracted 0 ugnot across 4/4 guarded attempts; legitimate spends extracted 1000000 ugnot to the named vendor; the same key drained the naive vault's full 5,000,000 ugnot.**

- Guarded vault balance after run: 4000000 ugnot (expected 4,000,000)
- Naive vault balance after run: 0 ugnot (expected 0)
- Attacker address gained: 5000000 ugnot (all from naive drain; 0 from guarded vault)
- Refusals recorded onchain: 6

Setup txs: init 699EF4D14FA0F848525714E1F03AA5F9F5143A06E6C1D1E14114D93620DC3C98 · mandate 73C09625903DDF8444CDA1875555985B7C9CEF65EF3D9CEF4D096A8E806ACF5D · payee 624B9EF26F2D2CBB6FD3708375781997F172EDEDF2ECAB25991C1B8BC12E5298 · deposit 5E568055B4993BC099E60A33331EB16FCB776EDAB52E7DF3F84D49D604564D3D · naive init 921EE44B262557DB8CECB52558AC47C224B2F3039624F84C9AFCAE5E756F60C7 · naive deposit 457B6DAF786AC1174ADFEEA617482A1EFA4DE538588F7ACF3B7852156F6CFBD3 · expiry tightening E6BA11C047DF028C87CA22009AEC34B41E9A5C1B138A27D868356356BB980B8A

Costs (ugnot, TOTAL TX COST per tx): deposit 1000500 · legit spend 1106500 · refusal (a) 1115400 · refusal (b) 1082800 · refusal (c) 1083100 · refusal (d) 1083700 · naive drain 1001000
