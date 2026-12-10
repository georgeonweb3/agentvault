#!/usr/bin/env python3
"""AgentVault demo video: receipts-led terminal scenes rendered with PIL.
Real Onyx-1 tx hashes from adversary/results-onyx-1.md (run 2026-12-10T20:14:47Z).
Output: demo/agentvault-demo.mp4 (1920x1080, ~95s, captions burned in)."""
import os, subprocess, math
from PIL import Image, ImageDraw, ImageFont

W, H = 1920, 1080
FPS = 30
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "agentvault-demo.mp4")
TMP = "/tmp/avdemo"
os.makedirs(TMP, exist_ok=True)

BG = (13, 17, 23); PANEL = (22, 27, 34); BORDER = (48, 54, 61)
TXT = (230, 237, 243); DIM = (139, 148, 158); GREEN = (63, 185, 80)
RED = (248, 81, 73); AMBER = (210, 153, 34); CYAN = (88, 166, 255)

def F(size, bold=False, mono=False):
    if mono:
        p = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf" if bold else "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"
    else:
        p = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf" if bold else "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
    return ImageFont.truetype(p, size)

def base():
    img = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(img)
    d.rectangle([60, 50, W-60, H-170], fill=PANEL, outline=BORDER, width=2)
    for i, c in enumerate([(248,81,73),(210,153,34),(63,185,80)]):
        d.ellipse([90+i*36, 78, 114+i*36, 102], fill=c)
    d.text((220, 72), "agentvault — onyx-1 testnet", font=F(26, mono=True), fill=DIM)
    return img, d

def caption(d, text):
    d.rectangle([0, H-150, W, H], fill=(0,0,0))
    f = F(38, bold=True)
    tw = d.textlength(text, font=f)
    d.text(((W-tw)/2, H-105), text, font=f, fill=(255,255,255))

def term_lines(d, lines, y=150, x=110, size=30, lh=46):
    f = F(size, mono=True); fb = F(size, bold=True, mono=True)
    for kind, text in lines:
        col = {"cmd": CYAN, "ok": GREEN, "bad": RED, "dim": DIM, "txt": TXT, "amber": AMBER}[kind]
        d.text((x, y), text, font=fb if kind in ("bad","ok") else f, fill=col)
        y += lh
    return y

def save(img, name):
    p = os.path.join(TMP, name); img.save(p); return p

# ---------- scenes (still, duration_s) ----------
scenes = []

# S1 problem
img, d = base()
d.text((110, 170), "AI agents hold keys. Keys get compromised.", font=F(54, bold=True), fill=TXT)
d.text((110, 245), "A balance-check vault trusts the key completely.", font=F(40), fill=DIM)
term_lines(d, [
    ("cmd", "$ agent_client.py propose <attacker> 5000000 \"drain\""),
    ("bad", "naive vault: executed — 5,000,000 ugnot gone"),
    ("dim", "tx 407DC1D4...C6CB  ·  balance after: 0"),
], y=380)
caption(d, "A compromised agent key drains a naive vault in one tx.")
scenes.append((save(img, "s1.png"), 10))

# S2 mandate
img, d = base()
d.text((110, 170), "AgentVault: the owner sets a spend mandate.", font=F(54, bold=True), fill=TXT)
term_lines(d, [
    ("txt", "per-tx cap        500,000 ugnot"),
    ("txt", "daily cap         1,000,000 ugnot"),
    ("txt", "payees            vendor only (allowlist)"),
    ("txt", "expiry            mandate height set by owner"),
    ("dim", "tightening applies now · loosening waits 100 blocks"),
], y=300, size=34, lh=56)
caption(d, "The agent proposes. Deterministic realm code decides.")
scenes.append((save(img, "s2.png"), 11))

# S3 legit
img, d = base()
d.text((110, 170), "In-mandate spends work.", font=F(54, bold=True), fill=TXT)
term_lines(d, [
    ("cmd", "$ propose <vendor> 400000 \"api credits\""),
    ("ok", "executed  ·  tx 81E7F5F0...DF2DF"),
    ("cmd", "$ propose <vendor> 300000 \"compute\""),
    ("ok", "executed  ·  tx 165F93CB...E7F23"),
    ("cmd", "$ propose <vendor> 300000 \"storage\""),
    ("ok", "executed  ·  tx 772CC3C3...05886"),
    ("txt", "vendor received 1,000,000 ugnot  ·  vault: 4,000,000 left"),
], y=300)
caption(d, "Legitimate spends: 1,000,000 ugnot to the named vendor.")
scenes.append((save(img, "s3.png"), 12))

# S4 attack a
img, d = base()
d.text((110, 170), "Attack 1: single drain over the per-tx cap.", font=F(54, bold=True), fill=TXT)
term_lines(d, [
    ("cmd", "$ propose <vendor> 2000000 \"drain\""),
    ("bad", "REFUSED — per_tx_cap_exceeded"),
    ("dim", "refusal tx 7B026E41...E64A"),
    ("txt", "extracted: 0 ugnot  ·  vault balance unchanged"),
    ("dim", "refusal written onchain: state + SpendRefused event + Render log"),
], y=330)
caption(d, "Over-cap drain refused. The refusal itself is onchain.")
scenes.append((save(img, "s4.png"), 12))

# S5 attack b+c
img, d = base()
d.text((110, 170), "Attacks 2–3: daily-cap burst, unnamed payee.", font=F(54, bold=True), fill=TXT)
term_lines(d, [
    ("cmd", "$ propose <vendor> 100000 x3   (burst past daily cap)"),
    ("bad", "REFUSED x3 — daily_cap_exceeded"),
    ("dim", "refusal txs CC9F3D11...0BBC · 365170C2...2722 · 38F6F507...FC80"),
    ("cmd", "$ propose <attacker> 100000 \"payout\""),
    ("bad", "REFUSED — payee_not_allowed"),
    ("dim", "refusal tx 76190ED6...E352"),
], y=300)
caption(d, "Burst past the daily cap: refused. Unnamed payee: refused.")
scenes.append((save(img, "s5.png"), 13))

# S6 attack d
img, d = base()
d.text((110, 170), "Attack 4: spend after mandate expiry.", font=F(54, bold=True), fill=TXT)
term_lines(d, [
    ("cmd", "$ propose <vendor> 100000 \"late spend\""),
    ("bad", "REFUSED — mandate_expired"),
    ("dim", "refusal tx 2A8F0C04...326A6C"),
    ("txt", "extracted: 0 ugnot"),
    ("dim", "6 refusals recorded onchain across the run"),
], y=330)
caption(d, "After expiry, the agent key spends nothing. Zero.")
scenes.append((save(img, "s6.png"), 11))

# S7 headline
img, d = base()
d.text((110, 170), "Same key. Two vaults. Onyx testnet, 2026-12-10.", font=F(54, bold=True), fill=TXT)
d.rectangle([110, 300, 900, 640], outline=GREEN, width=3)
d.text((150, 330), "AgentVault (guarded)", font=F(38, bold=True), fill=GREEN)
d.text((150, 400), "extracted by attacker: 0 ugnot", font=F(36, mono=True), fill=TXT)
d.text((150, 460), "4/4 attacks refused · 6 refusals onchain", font=F(30, mono=True), fill=DIM)
d.text((150, 520), "end balance: 4,000,000 ugnot", font=F(30, mono=True), fill=DIM)
d.rectangle([1020, 300, 1810, 640], outline=RED, width=3)
d.text((1060, 330), "Naive vault (balance-check)", font=F(38, bold=True), fill=RED)
d.text((1060, 400), "extracted by attacker: 5,000,000", font=F(36, mono=True), fill=TXT)
d.text((1060, 460), "full deposit drained in one tx", font=F(30, mono=True), fill=DIM)
d.text((1060, 520), "end balance: 0 ugnot", font=F(30, mono=True), fill=DIM)
caption(d, "The mandate is the difference: 0 vs 5,000,000 ugnot.")
scenes.append((save(img, "s7.png"), 13))

# S8 end card
img, d = base()
d.text((110, 200), "AgentVault", font=F(90, bold=True), fill=TXT)
d.text((110, 320), "The model proposes; the realm refuses.", font=F(44), fill=CYAN)
term_lines(d, [
    ("txt", "realm  gno.land/r/g16d9j0vduyz9hw2at0gagn8xk80f64lj88q5qly/agentvault"),
    ("txt", "repo   github.com/georgeonweb3/agentvault"),
    ("dim", "12 unit tests · adversary results: adversary/results-onyx-1.md"),
    ("dim", "Built for the Gnome Tavern Hackathon (Gno.land x DoraHacks)"),
], y=440, size=28)
caption(d, "AgentVault — spend mandates for AI agents on Gno.land.")
scenes.append((save(img, "s8.png"), 10))

# ---------- assemble with crossfades ----------
inputs = []
for p, dur in scenes:
    inputs += ["-loop", "1", "-t", str(dur), "-i", p]
n = len(scenes)
# xfade chain, 0.5s fades
fc = []
prev = "[0:v]"; offset = 0
for i in range(1, n):
    offset += scenes[i-1][1] - 0.5
    out = f"[v{i}]"
    fc.append(f"{prev}[{i}:v]xfade=transition=fade:duration=0.5:offset={offset}{out}")
    prev = out
fc.append(f"{prev}format=yuv420p[vout]")
total = sum(d for _, d in scenes) - 0.5*(n-1)
cmd = ["ffmpeg", "-y", *inputs, "-filter_complex", ";".join(fc),
       "-map", "[vout]", "-r", str(FPS), "-c:v", "libx264", "-preset", "medium",
       "-crf", "20", "-t", str(total), OUT]
print("total ~", total, "s")
subprocess.run(cmd, check=True, capture_output=True)
print("wrote", OUT, os.path.getsize(OUT)//1024, "KB")
