<div align="center">

<h1>vps-ip-check</h1>

[![Release](https://img.shields.io/github/v/release/CatEacc/vps-ip-check?style=flat-square&color=10b981&label=Release)](https://github.com/CatEacc/vps-ip-check/releases)
[![Stars](https://img.shields.io/github/stars/CatEacc/vps-ip-check?style=flat-square&color=06b6d4&label=Stars)](https://github.com/CatEacc/vps-ip-check/stargazers)
[![CI](https://img.shields.io/github/actions/workflow/status/CatEacc/vps-ip-check/ci.yml?style=flat-square&label=CI)](https://github.com/CatEacc/vps-ip-check/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-f59e0b?style=flat-square)](../LICENSE)

<p>
  <a href="../README.md"><b>中文文档</b></a> ·
  <b>English</b> ·
  <a href="#quick-start"><b>Quick Start</b></a> ·
  <a href="#ready-to-import-anti-leak-rules"><b>4-Client Anti-Leak Rules</b></a> ·
  <a href="#faq"><b>FAQ</b></a> ·
  <a href="https://cateacc.github.io/"><b>Portal</b></a>
</p>

<p>
  <strong>No fake 0-100 purity scores · 6-DB objective IP check · Relay leak audit · Claude cache cleanup · 4-client anti-leak rules</strong>
</p>

<img src="./ipcheck_preview.png" alt="vps-ip-check Interactive Menu and 6-DB IP Check Demo" width="90%">

</div>

Objective exit-IP inspection, relay VPS leak auditing, Claude Code telemetry/cache sanitization, and ready-to-import anti-leak rules for **Claude / Claude Code / OpenAI / Gemini** and **Meta / TikTok** workflows on **Linux, macOS, Windows, and VPS**.

---

## Pick What You Need

| Goal | Command / Link |
| :--- | :--- |
| Inspect exit IP across 6 databases + PTR + AI platform reachability | `check.sh --ip` or Windows `check.ps1` |
| Audit a `3x-ui` / `Xray` / `sing-box` relay VPS for routing leaks | `check.sh --relay` |
| Back up & clean stale local Claude credentials/caches before switching accounts | `check.sh --clean --reset-auth` / `check.ps1 -Clean -ResetAuth` |
| Import ready-made anti-leak rules (blocks QUIC + STUN + 280+ AI/telemetry domains) | Copy a direct URL from [4-Client Anti-Leak Rules](#ready-to-import-anti-leak-rules) |

---

## Quick Start

### Linux / macOS / VPS

```bash
# Interactive menu
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh)
```

<details>
<summary><b>Direct CLI Flags</b></summary>

```bash
# 1. Inspect current exit IP across 6 databases & platform reachability
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh) --ip

# 2. Test a specific SOCKS5 / HTTP residential exit proxy
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh) --ip --proxy socks5h://user:pass@host:port

# 3. Audit local 3x-ui / Xray / sing-box relay configs for routing leaks
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh) --relay

# 4. Audit OTLP (4317/4318) telemetry & disable non-essential Claude Code reporting (Datadog / Statsig)
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh) --clean

# 5. Back up & clean stale local Claude credentials/caches before switching accounts
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh) --clean --reset-auth

# 6. Generate anti-leak rules (v2rayN / Mihomo / Shadowrocket) & Claude Code IP-drift guard
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh) --gen
```

</details>

### Windows (PowerShell)

```powershell
# Inspect exit IP & local environment (read-only)
irm https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.ps1 | iex

# Disable non-essential telemetry / back up & clean stale Claude caches
$s = irm https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.ps1
& ([scriptblock]::Create($s)) -Clean
& ([scriptblock]::Create($s)) -Clean -ResetAuth
```

---

## Ready-to-Import Anti-Leak Rules

Blocks **UDP 443 (QUIC)** and **WebRTC STUN**, routes **280+ AI & telemetry domains** (Claude + Datadog/Statsig/Sentry, OpenAI, Gemini/Antigravity, Grok, Perplexity, Cursor, Copilot) strictly through your chosen proxy exit:

| Client | Import Method | Direct Rule URL |
| :--- | :--- | :--- |
| **v2rayN (Desktop)** | Routing -> Add -> **Import from subscription URL** (Domain strategy: `IPIfNonMatch`) | `https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/v2rayn_ai_antileak.json` |
| **v2rayNG (Android)** | Copy full JSON from URL -> Routing -> `⋮` -> **Import from clipboard** (`IPIfNonMatch`) | `https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/v2rayn_ai_antileak.json` |
| **Shadowrocket (iOS)** | Config -> `+` -> Paste URL -> Enable -> Global Routing: `Config` | `https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/shadowrocket_ai_antileak.conf` |
| **Mihomo / FlClash / Mihomo Party** | Merge rule snippet or use [vps-clash-runbook](https://github.com/CatEacc/vps-clash-runbook) | `https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/mihomo_ai_antileak.yaml` |

---

## FAQ

### Why no "0-100 IP purity score"?
Major databases (MaxMind, IPinfo, IP2Location) do not have a percentage "purity score". `vps-ip-check` prints raw, verifiable fields from **IPinfo, IP2Location, RIR RDAP, ip-api, ipapi.is, and DoH PTR** alongside live platform checks so you can make objective decisions.

### Why audit Claude Code OTLP / Datadog / Statsig telemetry?
Even when `api.anthropic.com` goes through a clean residential proxy, background telemetry or feature-flag requests (Datadog, Statsig, Sentry) can bypass loose routing rules and exit via a local IP, creating split-IP signals. `--clean` and the anti-leak rules eliminate that split.

### Does `--clean --reset-auth` delete my files permanently?
No. Before clearing stale credentials or caches, the script creates a timestamped backup under `~/.claude_backup_*` so nothing is lost.

---

## CatEacc Open-Source Suite

| Repository | Purpose |
| :--- | :--- |
| [CatEacc/vps-ip-check](https://github.com/CatEacc/vps-ip-check) | Multi-database IP quality inspection, VPS leak audit, and Claude OTLP/Datadog telemetry check |
| [CatEacc/vps-xray-runbook](https://github.com/CatEacc/vps-xray-runbook) | Xray-core & 3x-ui one-click deployment (`setup.sh` & `pure.sh`) |
| [CatEacc/vps-singbox-runbook](https://github.com/CatEacc/vps-singbox-runbook) | sing-box v1.14+ zero-deprecation single-binary deployment (`singbox.sh`) |
| [CatEacc/vps-clash-runbook](https://github.com/CatEacc/vps-clash-runbook) | Clash / Mihomo / FlClash / Shadowrocket / v2rayN client setup & AI anti-leak rules |
| [CatEacc/vps-linux-tuning](https://github.com/CatEacc/vps-linux-tuning) | Linux kernel BBR + FQ tuning, anti-OOM buffers, and TCP 25 guard |
