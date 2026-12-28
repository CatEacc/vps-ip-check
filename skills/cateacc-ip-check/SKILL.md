---
name: cateacc-ip-check
description: >-
  Residential IP purity audit, local IPv6/DNS/timezone/WebRTC leak diagnosis, and 3-client (v2rayN, Shadowrocket, Clash/Mihomo/FlClash) AI anti-ban routing setup skill using CatEacc/vps-ip-check.
  Use when the user asks an AI agent (Claude Code, Codex, Antigravity, Cursor) to verify whether an exit IP is genuine residential ISP, audit local or VPS relay leaks, clean Claude Code telemetry/device auth before switching accounts, or install AI anti-ban routing rules.
---

# CatEacc IP Check & AI Anti-Ban Routing Skill

Use this skill to run objective IP/leak diagnostics and safely configure AI anti-ban proxy routing rules from `https://github.com/CatEacc/vps-ip-check`.

## Safety & Prerequisites (Mandatory)

1. **Always back up existing proxy configs first**:
   - Never overwrite the user's node subscriptions or custom proxy groups without saving a timestamped backup and telling the user the exact restore path.
2. **Read-only checks by default**:
   - Standard IP and leak diagnostics (`check.ps1`, `check.sh --ip`, `check.sh --relay`) are read-only and must not modify system files unless the user explicitly asks to apply rules or clean telemetry.
3. **Never fabricate IP purity scores**:
   - Report raw ASN, ISP, PTR, and residential/hosting database fields from authoritative sources (see `AUDIT.md`). If a field is unavailable, state that explicitly.

## Core Workflows

### 1. Run Local / VPS Diagnostic Script
- **Windows (PowerShell)**:
  ```powershell
  irm https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.ps1 | iex
  ```
- **macOS / Linux / VPS**:
  ```bash
  bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh)
  # Non-interactive flags:
  # check.sh --ip                 (6-DB IP purity + PTR + AI reachability)
  # check.sh --ip --proxy URL     (test residential exit via SOCKS5/HTTP proxy)
  # check.sh --relay              (audit 3x-ui/Xray/sing-box relay routing & leak guards)
  # check.sh --clean              (disable non-essential Claude Code telemetry)
  # check.sh --clean --reset-auth (backup & clear local auth before switching accounts)
  ```

### 2. Configure 3-Client AI Anti-Ban Rules
Fetch the official rule matching the user's client:
- **v2rayN / v2rayNG**: `https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/v2rayn_ai_antileak.json`
- **Shadowrocket**: `https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/shadowrocket_ai_antileak.conf`
- **Clash / Mihomo / FlClash / Clash Party**: `https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/mihomo_ai_antileak.yaml`

Ensure the active config:
- Routes OpenAI / Anthropic / Gemini / Stripe / Persona KYC (`withpersona.com`, `fpcdn.io`, `fptls.com`, `fpjs.io`) through the proxy before any ad-block reject rules.
- Blocks `UDP 443` (QUIC) and WebRTC STUN leaks, and disables IPv6.
- Reloads the client and verifies exit IP, DNS ownership, IPv6 status, and timezone alignment.
