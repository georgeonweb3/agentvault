# AgentVault agent client

`agent_client.py` is how an AI agent drives AgentVault. It exposes the
three things an agent actually needs:

```bash
python3 client/agent_client.py status     # read mandate + balance
python3 client/agent_client.py propose <to-address> <ugnot> <memo>
python3 client/agent_client.py refusals  # read the refusal log
python3 client/agent_client.py spends
```

## gnomcp: what is real here, honestly

Reads go through **gnomcp** (the Gno MCP server, `gnoverse/gno-mcp`
v0.13.1) when the binary is available: the client speaks MCP JSON-RPC
over stdio (`initialize` → `tools/list` → `tools/call` on the server's
eval tool) against the configured chain. Every read is labelled
`[via gnomcp]` or `[via gnokey qeval — gnomcp unavailable]` so the
transport is never ambiguous.

Writes (`propose`) are signed with the agent's `gnokey` key. gnomcp
v0.13.1 describes itself as work-in-progress, unaudited, pre-release,
with its session write path being reworked; we did not put the agent's
signing key behind a pre-release write path when `gnokey` signs the
identical `MsgCall` deterministically. The agent's decision surface is
unchanged: read the mandate (gnomcp), propose a spend (signed call),
read back `executed` or the refusal reason and its onchain record
(gnomcp). An MCP host (Claude Code, Cursor, …) can drive the same flow
by registering gnomcp and calling `ProposeSpend` through its tools; the
realm does not care which client framed the call — it checks the
mandate either way. That is the design point.

Install gnomcp (binary used for the recorded run):
`https://github.com/gnoverse/gno-mcp/releases/tag/v0.13.1`
(`gno-mcp_linux_amd64.tar.gz`, sha256
`4dfea4d2128250e29e280cb58eb92ec1d4e34b562608681fa745298f0ace61a5`).

## Configuration

| Env | Default | Meaning |
|---|---|---|
| `AV_REMOTE` | `http://127.0.0.1:26657` | chain RPC (testnet: `https://rpc.onyx.testnets.gno.land:443`) |
| `AV_CHAINID` | `dev` | chain id (testnet: `onyx-1`) |
| `AV_KEYHOME` | `../keys` next to repo | gnokey home with `av-owner`/`av-agent` keys |
| `AV_PASS` | `agentvault-test` | test-key password (testnet/local only) |
| `AV_VAULT_PATH` | `gno.land/r/<owner>/agentvault` | realm path |
| `GNOMCP_BIN` | `~/workspace/tools/gnomcp/gnomcp` | gnomcp binary |
