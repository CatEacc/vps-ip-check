<div align="center">

<h1>vps-ip-check</h1>

[![Release](https://img.shields.io/github/v/release/CatEacc/vps-ip-check?style=flat-square&color=10b981&label=Release)](https://github.com/CatEacc/vps-ip-check/releases)
[![Stars](https://img.shields.io/github/stars/CatEacc/vps-ip-check?style=flat-square&color=06b6d4&label=Stars)](https://github.com/CatEacc/vps-ip-check/stargazers)
[![CI](https://img.shields.io/github/actions/workflow/status/CatEacc/vps-ip-check/ci.yml?style=flat-square&label=CI)](https://github.com/CatEacc/vps-ip-check/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-f59e0b?style=flat-square)](LICENSE)

<p>
  <a href="README.md"><b>中文文档</b></a> ·
  <a href="#quick-start"><b>Quick Start</b></a> ·
  <a href="#core-capabilities"><b>Capabilities</b></a> ·
  <a href="#faq"><b>FAQ</b></a> ·
  <a href="https://cateacc.github.io/"><b>Portal</b></a>
</p>

<img src="./ip_check_preview.png" alt="vps-ip-check Terminal Preview" width="760">

</div>

Objective exit-IP inspection, relay VPS leak auditing, Claude Code telemetry/cache sanitization, and anti-leak routing rule generation for **Claude / Claude Code / OpenAI** and **Meta / TikTok** workflows.

**Design Philosophy:**
- **No Fake "0-100 Purity Scores"**: Displays raw, objective fields from **IPinfo, IP2Location, RIR RDAP, ip-api, ipapi.is, and DoH PTR** alongside live platform reachability tests.
- **Focus on Controllable Risk**: Does not falsely promise "100% ban-proof IPs"; instead eliminates controllable network leaks, telemetry split-routing (OTLP / Datadog / Statsig), and stale local account cache linkage.

---

## Quick Start

### Linux / macOS / VPS

```bash
# Interactive menu
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh)

# 1. Inspect current exit IP across multiple databases & platform reachability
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

### Windows (PowerShell)

```powershell
# Inspect exit IP & local environment
irm https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.ps1 | iex
```

---

## Core Capabilities

| Flag / Mode | Function |
| :--- | :--- |
| `--ip` | Queries IPinfo, IP2Location, RIR RDAP, ip-api, ipapi.is, and DoH PTR; checks ASN type (ISP/Residential vs Hosting) and live AI/streaming reachability |
| `--relay` | Audits local `3x-ui`, `Xray`, and `sing-box` server configs for DNS leaks, missing TCP 25 blocks, or misrouted outbound rules |
| `--clean` | Audits OTLP (`4317`/`4318`) / Datadog / Statsig telemetry endpoints and configures clean Claude Code environment settings |
| `--clean --reset-auth` | Safely backs up and clears stale `~/.claude.json`, Statsig, and Desktop caches before switching to a new account |
| `--gen` | Generates ready-to-use anti-leak routing rulesets for `v2rayN`, `Mihomo / Clash`, and `Shadowrocket`, plus an IP-drift guard |

---

## FAQ

### Why does `vps-ip-check` audit Claude Code OTLP / Datadog / Statsig telemetry?
Even when `api.anthropic.com` goes through a clean residential proxy, background telemetry or feature-flag requests (such as Datadog, Statsig, or Sentry) can bypass loose routing rules and exit via a local or datacenter IP, creating split-IP signals. `--clean` and `--gen` ensure telemetry is either disabled or strictly routed through the same exit.

### Does `--clean --reset-auth` delete my files permanently?
No. Before clearing stale credentials or caches, the script creates a timestamped backup archive so you can inspect or restore anything if needed.

---

## CatEacc Open-Source Suite

| Repository | Purpose |
| :--- | :--- |
| [CatEacc/vps-ip-check](https://github.com/CatEacc/vps-ip-check) | Multi-database IP quality inspection, VPS leak audit, and Claude OTLP/Datadog telemetry check |
| [CatEacc/vps-xray-runbook](https://github.com/CatEacc/vps-xray-runbook) | Xray-core & 3x-ui one-click deployment (`setup.sh` & `pure.sh`) |
| [CatEacc/vps-singbox-runbook](https://github.com/CatEacc/vps-singbox-runbook) | sing-box v1.14.8 zero-deprecation single-binary deployment (`singbox.sh`) |
| [CatEacc/vps-clash-runbook](https://github.com/CatEacc/vps-clash-runbook) | Clash / Mihomo / FlClash / Shadowrocket / v2rayN client setup & AI anti-leak rules |
| [CatEacc/vps-linux-tuning](https://github.com/CatEacc/vps-linux-tuning) | Linux kernel BBR + FQ tuning, anti-OOM buffers, and TCP 25 guard |
