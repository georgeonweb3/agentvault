#!/usr/bin/env python3
"""AgentVault agent client — the AI-agent surface of the vault.

This is how an AI agent drives AgentVault:

  * Reads (mandate, balance, refusal log) go through gnomcp, the Gno MCP
    server (gnoverse/gno-mcp), when the binary is available: the client
    speaks MCP JSON-RPC over stdio to `gnomcp` and calls its eval/read
    tools against the configured chain profile. If gnomcp is absent, the
    client falls back to `gnokey query vm/qeval` — the same ABCI query
    gnomcp issues under the hood — and says so.
  * Writes (ProposeSpend) are signed with the agent's gnokey key. gnomcp
    v0.13.1's write/session path is pre-release and being reworked (per
    its own README), so signing stays with gnokey; the agent's *decision*
    surface — read the mandate, propose a spend, read the refusal — is
    identical either way. See client/README.md.

Usage:
  agent_client.py status                  # mandate + balance (gnomcp read)
  agent_client.py propose <to> <ugnot> <memo...>
  agent_client.py refusals                # refusal log (gnomcp read)
  agent_client.py spends

Environment: AV_REMOTE, AV_CHAINID, AV_KEYHOME, AV_PASS, AV_VAULT_PATH,
GNOMCP_BIN (default: ~/workspace/tools/gnomcp/gnomcp, then PATH).
"""

import json
import os
import shutil
import subprocess
import sys
import time

REMOTE = os.environ.get("AV_REMOTE", "http://127.0.0.1:26657")
CHAINID = os.environ.get("AV_CHAINID", "dev")
KEYHOME = os.environ.get("AV_KEYHOME", os.path.expanduser(
    "~/workspace/opportunity-scan/gnome-tavern-20261210/keys"))
PASS = os.environ.get("AV_PASS", "agentvault-test")
AGENT_KEY = os.environ.get("AV_AGENT_KEY", "av-agent")
GNOKEY = (os.environ.get("GNOKEY_BIN") or shutil.which("gnokey")
          or os.path.expanduser("~/.gno/bin/gnokey"))


def addr_of(key):
    # Retry: concurrent gnokey calls can briefly lock the keybase.
    for _ in range(6):
        out = subprocess.run(
            [GNOKEY, "list", "-home", KEYHOME],
            capture_output=True, text=True).stdout
        for line in out.splitlines():
            if f" {key} " in line and "addr:" in line:
                return line.split("addr:")[1].split()[0]
        time.sleep(1)
    raise SystemExit(f"key {key} not found in {KEYHOME}")


OWNER_ADDR = addr_of("av-owner")
VAULT_PATH = os.environ.get(
    "AV_VAULT_PATH", f"gno.land/r/{OWNER_ADDR}/agentvault")


def gnomcp_bin():
    p = os.environ.get("GNOMCP_BIN") or os.path.expanduser(
        "~/workspace/tools/gnomcp/gnomcp")
    if os.path.exists(p):
        return p
    return shutil.which("gnomcp")


def mcp_eval(expr):
    """Evaluate a realm expression through gnomcp's MCP tools.

    Speaks MCP JSON-RPC over stdio: initialize, tools/list (to discover
    the eval tool name for this gnomcp version), then tools/call.
    Returns the tool result text, or None if gnomcp is unavailable.
    """
    binary = gnomcp_bin()
    if not binary:
        return None
    proc = subprocess.Popen(
        [binary], stdin=subprocess.PIPE, stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL, text=True)
    try:
        def send(obj):
            proc.stdin.write(json.dumps(obj) + "\n")
            proc.stdin.flush()

        def recv(want_id):
            for line in proc.stdout:
                try:
                    msg = json.loads(line)
                except json.JSONDecodeError:
                    continue
                if msg.get("id") == want_id:
                    return msg
            return None

        send({"jsonrpc": "2.0", "id": 1, "method": "initialize", "params": {
            "protocolVersion": "2024-11-05", "capabilities": {},
            "clientInfo": {"name": "agentvault-client", "version": "1.0"}}})
        if recv(1) is None:
            return None
        send({"jsonrpc": "2.0", "method": "notifications/initialized"})
        send({"jsonrpc": "2.0", "id": 2, "method": "tools/list"})
        tools_msg = recv(2)
        if not tools_msg:
            return None
        tools = tools_msg.get("result", {}).get("tools", [])
        eval_tool = None
        for t in tools:
            name = t.get("name", "")
            if "eval" in name or "query" in name:
                eval_tool = t
                break
        if eval_tool is None:
            return None
        props = eval_tool.get("inputSchema", {}).get("properties", {})
        profile = "testnet" if CHAINID == "onyx-1" else "local"
        args = {}
        for k in props:
            if k in ("expr", "expression", "query", "data", "code"):
                # gno_eval takes the realm in `path` and a bare expr.
                args[k] = expr
            elif k in ("pkgPath", "pkgpath", "package", "path"):
                args[k] = VAULT_PATH
            elif k == "profile":
                args[k] = profile
        send({"jsonrpc": "2.0", "id": 3, "method": "tools/call",
              "params": {"name": eval_tool["name"], "arguments": args}})
        res = recv(3)
        if not res:
            return None
        content = res.get("result", {}).get("content", [])
        return "\n".join(c.get("text", "") for c in content)
    finally:
        proc.kill()


def qeval(expr):
    """Read via gnomcp if available, else gnokey ABCI qeval."""
    via_mcp = mcp_eval(expr)
    if via_mcp is not None:
        print(f"[via gnomcp] {expr}")
        return via_mcp
    print(f"[via gnokey qeval — gnomcp unavailable] {expr}")
    out = subprocess.run(
        [GNOKEY, "query", "vm/qeval", "-remote", REMOTE,
         "-data", f"{VAULT_PATH}.{expr}"],
        capture_output=True, text=True)
    return (out.stdout + out.stderr).strip()


def propose(to, amount, memo):
    cmd = [GNOKEY, "maketx", "call", "-home", KEYHOME,
           "-insecure-password-stdin", "-pkgpath", VAULT_PATH,
           "-func", "ProposeSpend", "-args", to, "-args", str(amount),
           "-args", memo, "-gas-fee", "1000000ugnot",
           "-gas-wanted", "10000000", "-broadcast",
           "-chainid", CHAINID, "-remote", REMOTE, AGENT_KEY]
    out = subprocess.run(cmd, input=PASS + "\n",
                         capture_output=True, text=True)
    print(out.stdout)
    if out.returncode != 0:
        print(out.stderr, file=sys.stderr)
    return out.returncode


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        return 1
    cmd = sys.argv[1]
    if cmd == "status":
        print(qeval("GetMandate()"))
        print(qeval("Balance()"))
        print(qeval("Totals()"))
    elif cmd == "propose":
        return propose(sys.argv[2], int(sys.argv[3]),
                       " ".join(sys.argv[4:]) or "agent spend")
    elif cmd == "refusals":
        print(qeval("RefusalCount()"))
        print(qeval('Render("refusals")'))
    elif cmd == "spends":
        print(qeval('Render("spends")'))
    else:
        print(f"unknown command: {cmd}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
