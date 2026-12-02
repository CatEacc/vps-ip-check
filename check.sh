#!/usr/bin/env bash
# ==============================================================================
# 猫e/acc (CatEacc) - 网络环境体检、中转防漏审计与 Claude 遥测/缓存净化工具
# Repo    : https://github.com/CatEacc/vps-ip-check
# Channel : https://t.me/CatCryptoMaster
# Objective network diagnostics (no score sites), relay config leak audit,
# telemetry/cache hygiene (OTLP 4317/4318, Datadog, Statsig), and client rules.
# ==============================================================================

set -euo pipefail

VERSION="1.1.0"
PROXY_ARG=""
MODE="menu"
RESET_AUTH=0
GEN_OUT_DIR="${PWD}/vps-ip-check-output"

if [ -t 1 ]; then
  C_RESET="\033[0m"
  C_BOLD="\033[1m"
  C_DIM="\033[2m"
  C_GREEN="\033[32m"
  C_YELLOW="\033[33m"
  C_RED="\033[31m"
  C_CYAN="\033[36m"
else
  C_RESET="" C_BOLD="" C_DIM="" C_GREEN="" C_YELLOW="" C_RED="" C_CYAN=""
fi

ok()   { printf -- "${C_GREEN}[PASS]${C_RESET} %s\n" "$*"; }
warn() { printf -- "${C_YELLOW}[WARN]${C_RESET} %s\n" "$*"; }
fail() { printf -- "${C_RED}[FAIL]${C_RESET} %s\n" "$*"; }
info() { printf -- "${C_CYAN}[INFO]${C_RESET} %s\n" "$*"; }
hr()   { printf -- "%s------------------------------------------------------------%s\n" "$C_DIM" "$C_RESET"; }

usage() {
  cat <<'EOF'
vps-ip-check - Network Leak Audit, Relay Checker & Anti-Leak Toolkit

Usage:
  bash check.sh [options]

Options:
  --ip                   Run objective exit IP info & platform reachability probe
  --relay                Audit local 3x-ui / Xray / sing-box relay config for leaks
  --clean                Audit OTLP (4317/4318), disable Claude non-essential telemetry, check local cache
  --reset-auth           With --clean: back up and clear cached Claude login/device state (for account switch)
  --gen                  Generate anti-leak client rules (v2rayNG/Mihomo/Shadowrocket) & IP-drift guard
  --all                  Run --ip, --relay, and --clean (audit + telemetry lock)
  --proxy <URL>          Test a specific proxy exit (e.g. socks5h://user:pass@host:port or http://127.0.0.1:7890)
  --out <DIR>            Output directory for --gen (default: ./vps-ip-check-output)
  -h, --help             Show this help message
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --ip)         MODE="ip"; shift ;;
    --relay)      MODE="relay"; shift ;;
    --clean)      MODE="clean"; shift ;;
    --reset-auth) RESET_AUTH=1; shift ;;
    --gen)        MODE="gen"; shift ;;
    --all)        MODE="all"; shift ;;
    --proxy)      PROXY_ARG="${2:-}"; shift 2 ;;
    --out)        GEN_OUT_DIR="${2:-$GEN_OUT_DIR}"; shift 2 ;;
    -h|--help)    usage; exit 0 ;;
    *) echo "Unknown option: $1"; usage; exit 1 ;;
  esac
done

have_cmd() { command -v "$1" >/dev/null 2>&1; }

curl_base() {
  local extra=()
  if [ -n "$PROXY_ARG" ]; then
    extra+=(--proxy "$PROXY_ARG")
  fi
  curl -sS --max-time 10 -A "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36" "${extra[@]}" "$@"
}

# ==============================================================================
# MODULE 1: Objective Exit IP Info & Platform Reachability Probe
# ==============================================================================
run_ip_audit() {
  echo ""
  printf "${C_BOLD}=== [1/4] Outbound IPv4 / IPv6 & PTR Info ===${C_RESET}\n"
  hr

  local ipv4="" ipv6=""
  ipv4=$(curl_base -4 https://api.ipify.org 2>/dev/null || curl_base -4 https://ifconfig.me/ip 2>/dev/null || true)
  ipv4=$(printf "%s" "$ipv4" | tr -d '[:space:]')
  ipv6=$(curl_base -6 https://api64.ipify.org 2>/dev/null || true)
  ipv6=$(printf "%s" "$ipv6" | tr -d '[:space:]')

  if [ -z "$ipv4" ]; then
    fail "Failed to detect outbound IPv4 (check network or --proxy parameter)."
    return 1
  fi
  info "Outbound IPv4 : ${ipv4}"
  if [ -n "$ipv6" ] && [ "$ipv6" != "$ipv4" ]; then
    warn "Outbound IPv6 : ${ipv6} (IPv6 active; disable IPv6 on client to avoid unintended dual-stack leaks)"
  else
    ok "Outbound IPv6 : None / Disabled (zero IPv6 leak)"
  fi

  local ptr=""
  if have_cmd dig; then
    ptr=$(dig +short -x "$ipv4" 2>/dev/null | head -n 1 | sed 's/\.$//')
  elif have_cmd host; then
    ptr=$(host "$ipv4" 2>/dev/null | awk '/domain name pointer/{print $5}' | head -n 1 | sed 's/\.$//')
  elif have_cmd python3; then
    ptr=$(python3 -c "import socket; print(socket.gethostbyaddr('$ipv4')[0])" 2>/dev/null || true)
  fi
  info "PTR (rDNS)    : ${ptr:-None}"

  echo ""
  printf "${C_BOLD}=== [2/4] Western Network Metadata (ipinfo + IP2Location + RDAP + ip-api + ipapi.is) ===${C_RESET}\n"
  hr

  local ipinfo_json="" ip2loc_json="" rdap_json="" ipapi_json="" ipapicom_json=""
  local rdap_proxy=()
  if [ -n "$PROXY_ARG" ]; then
    rdap_proxy=(--proxy "$PROXY_ARG")
  fi
  ipinfo_json=$(curl_base -H "Accept: application/json" "https://ipinfo.io/${ipv4}/json" 2>/dev/null || true)
  ip2loc_json=$(curl_base -H "Accept: application/json" "https://api.ip2location.io/?ip=${ipv4}" 2>/dev/null || true)
  rdap_json=$(curl -sSL --max-time 10 -A "CatEacc-IP-Check/1.1" -H "Accept: application/rdap+json, application/json" "${rdap_proxy[@]}" "https://rdap.org/ip/${ipv4}" 2>/dev/null || true)
  ipapicom_json=$(curl_base "http://ip-api.com/json/${ipv4}?fields=status,country,countryCode,regionName,city,isp,org,as,hosting,proxy,mobile,query" 2>/dev/null || true)
  ipapi_json=$(curl_base "https://api.ipapi.is/?q=${ipv4}" 2>/dev/null || true)

  if have_cmd python3; then
    python3 - "$ipv4" "$ipinfo_json" "$ip2loc_json" "$rdap_json" "$ipapicom_json" "$ipapi_json" <<'PY'
import sys, json

ip, raw_info, raw_ip2loc, raw_rdap, raw_ipapicom, raw_ipapi = sys.argv[1:7]

try:
    d = json.loads(raw_info) if raw_info else {}
    if isinstance(d, dict) and d.get("ip"):
        print(f"[INFO] ipinfo.io     : {d.get('country','?')}, {d.get('region','?')}, {d.get('city','?')} | {d.get('org','?')} | TZ={d.get('timezone','?')}")
        if d.get("anycast"):
            print("[INFO] ipinfo.io     : Anycast=true")
except Exception:
    print("[INFO] ipinfo.io     : Unavailable / rate-limited")

try:
    l = json.loads(raw_ip2loc) if raw_ip2loc else {}
    if isinstance(l, dict) and l.get("ip"):
        print(f"[INFO] IP2Location   : {l.get('country_code','?')}, {l.get('region_name','?')}, {l.get('city_name','?')} | AS{l.get('asn','?')} ({l.get('as','?')}) | is_proxy={str(l.get('is_proxy', False)).lower()}")
except Exception:
    print("[INFO] IP2Location   : Unavailable / rate-limited")

try:
    r = json.loads(raw_rdap) if raw_rdap else {}
    if isinstance(r, dict) and (r.get("handle") or r.get("name")):
        cidrs = ", ".join(f"{c.get('v4prefix') or c.get('v6prefix')}/{c.get('length')}" for c in (r.get("cidr0_cidrs") or [])[:3])
        reg_names = []
        def walk_entities(ents):
            for e in (ents or []):
                roles = e.get("roles") or []
                if "registrant" in roles or "technical" in roles or not reg_names:
                    v = e.get("vcardArray") or []
                    if len(v) > 1 and isinstance(v[1], list):
                        for item in v[1]:
                            if isinstance(item, list) and len(item) >= 4 and item[0] == "fn" and item[3]:
                                if item[3] not in reg_names:
                                    reg_names.append(str(item[3]))
                walk_entities(e.get("entities"))
        walk_entities(r.get("entities"))
        reg_str = ", ".join(reg_names[:2]) if reg_names else "?"
        print(f"[INFO] RIR RDAP      : {r.get('handle','?')} ({r.get('name','?')}) | type={r.get('type','?')} | registrant={reg_str}" + (f" | cidr={cidrs}" if cidrs else ""))
except Exception:
    print("[INFO] RIR RDAP      : Unavailable / rate-limited")

try:
    c = json.loads(raw_ipapicom) if raw_ipapicom else {}
    if isinstance(c, dict) and c.get("status") == "success":
        print(f"[INFO] ip-api.com    : {c.get('countryCode','?')}, {c.get('regionName','?')}, {c.get('city','?')} | ISP={c.get('isp','?')} | Org={c.get('org','?')} | {c.get('as','?')}")
        print(f"[INFO] ip-api.com    : Flags -> hosting={str(c.get('hosting', False)).lower()}, proxy={str(c.get('proxy', False)).lower()}, mobile={str(c.get('mobile', False)).lower()}")
except Exception:
    print("[INFO] ip-api.com    : Unavailable / rate-limited")

try:
    a = json.loads(raw_ipapi) if raw_ipapi else {}
    if isinstance(a, dict) and a.get("ip"):
        asn = a.get("asn")
        comp = a.get("company")
        asn_str = f"AS{asn.get('asn','?')} ({asn.get('org','?')}, type={asn.get('type','?')})" if isinstance(asn, dict) else str(asn or "?")
        comp_str = f"{comp.get('name','?')} (type={comp.get('type','?')})" if isinstance(comp, dict) else str(comp or "?")
        print(f"[INFO] ipapi.is      : {asn_str} | Company={comp_str}")
except Exception:
    print("[INFO] ipapi.is      : Unavailable / rate-limited")
PY
  else
    printf "%s\n" "$ipinfo_json" | head -c 400; echo ""
  fi

  echo ""
  printf "${C_BOLD}=== [3/4] Platform Reachability & Geolocation Check ===${C_RESET}\n"
  hr

  local cf_trace="" cf_loc="" cf_colo="" cf_ip=""
  cf_trace=$(curl_base "https://www.cloudflare.com/cdn-cgi/trace" 2>/dev/null || true)
  cf_loc=$(printf "%s\n" "$cf_trace" | awk -F= '/^loc=/{print $2}')
  cf_colo=$(printf "%s\n" "$cf_trace" | awk -F= '/^colo=/{print $2}')
  cf_ip=$(printf "%s\n" "$cf_trace" | awk -F= '/^ip=/{print $2}')
  if [ -n "$cf_loc" ]; then
    info "Cloudflare    : loc=${cf_loc} | colo=${cf_colo} | seen_ip=${cf_ip}"
    if [ "$cf_loc" = "CN" ] || [ "$cf_loc" = "HK" ] || [ "$cf_loc" = "RU" ]; then
      fail "Cloudflare sees loc=${cf_loc} (restricted region for Claude/OpenAI)"
    else
      ok "Cloudflare sees supported region loc=${cf_loc}"
    fi
  else
    warn "Cloudflare trace unreachable."
  fi

  probe_endpoint() {
    local label="$1" url="$2" allow_curl_cf="${3:-0}"
    local hdr_file body_file code cf_mit
    hdr_file=$(mktemp)
    body_file=$(mktemp)
    code=$(curl_base -D "$hdr_file" -o "$body_file" -w "%{http_code}" "$url" 2>/dev/null || echo "000")
    cf_mit=$(grep -i '^cf-mitigated:' "$hdr_file" 2>/dev/null | tr -d '\r' | awk '{print $2}' || true)
    if [ "$code" = "000" ]; then
      fail "${label}: Connection failed / timeout"
    elif [ "$code" = "451" ] || grep -qiE "App unavailable|unsupported_country|not available in your country" "$body_file" 2>/dev/null; then
      fail "${label}: HTTP ${code} - Region blocked"
    elif [ -n "$cf_mit" ] || grep -qi "Just a moment..." "$body_file" 2>/dev/null; then
      if [ "$allow_curl_cf" = "1" ]; then
        info "${label}: Reachable (HTTP ${code}, CF JS challenge normal for non-browser curl TLS)"
      else
        warn "${label}: HTTP ${code} - Cloudflare Managed Challenge triggered"
      fi
    elif [ "$code" = "429" ]; then
      warn "${label}: HTTP 429 (rate-limited / shared exit)"
    else
      ok "${label}: Reachable (HTTP ${code}, no region block)"
    fi
    rm -f "$hdr_file" "$body_file"
  }

  probe_endpoint "Claude Web   " "https://claude.ai/login" 1
  probe_endpoint "Claude API   " "https://api.anthropic.com/" 0
  probe_endpoint "OpenAI Web   " "https://chatgpt.com/" 1
  probe_endpoint "Meta / FB    " "https://www.facebook.com/" 0

  local g_code="" g_loc="" g_hdr
  g_hdr=$(mktemp)
  g_code=$(curl_base -D "$g_hdr" -o /dev/null -w "%{http_code}" "https://www.google.com/search?q=test" 2>/dev/null || echo "000")
  g_loc=$(grep -i '^location:' "$g_hdr" 2>/dev/null | head -n 1 | tr -d '\r' || true)
  rm -f "$g_hdr"
  if [ "$g_code" = "429" ] || printf "%s" "$g_loc" | grep -qi "sorry/index"; then
    warn "Google Search : Captcha / 429 triggered"
  elif printf "%s" "$g_loc" | grep -qiE 'google\.cn|google\.com\.hk'; then
    fail "Google Search : Redirected to CN/HK (${g_loc}) - possible IP geolocation drift"
  elif [ "$g_code" = "200" ] || [ "$g_code" = "302" ]; then
    ok "Google Search : HTTP ${g_code} (no captcha, no CN/HK redirect)"
  else
    warn "Google Search : HTTP ${g_code}"
  fi

  echo ""
  printf "${C_BOLD}=== [4/4] Notes ===${C_RESET}\n"
  hr
  info "Ensure local client uses TUN + Remote/Fake DNS + IPv6 OFF + WebRTC leak protection."
  info "Note: IP attributes alone cannot guarantee zero platform/payment risk control."
}

# ==============================================================================
# MODULE 2: Relay VPS Config Leak Audit (3x-ui / Xray / sing-box)
# ==============================================================================
run_relay_audit() {
  echo ""
  printf "${C_BOLD}=== Relay VPS Configuration Leak Audit ===${C_RESET}\n"
  hr

  if have_cmd nft && nft list tables 2>/dev/null | grep -qE 'smtp_guard|att_guard'; then
    ok "Host firewall: nftables outbound TCP 25 guard table detected."
  else
    warn "Host firewall: No nftables smtp_guard table detected (recommend blocking outbound TCP 25)."
  fi

  local xray_cfg=""
  for p in /usr/local/x-ui/bin/config.json /etc/xray/config.json /usr/local/etc/xray/config.json; do
    if [ -f "$p" ]; then
      xray_cfg="$p"
      break
    fi
  done

  if [ -n "$xray_cfg" ]; then
    info "Found Xray config: ${xray_cfg}"
    if have_cmd python3; then
      python3 - "$xray_cfg" <<'PY'
import sys, json

path = sys.argv[1]
with open(path, encoding="utf-8") as f:
    cfg = json.load(f)

inbounds = cfg.get("inbounds", [])
outbounds = cfg.get("outbounds", [])
routing = cfg.get("routing", {})
rules = routing.get("rules", [])
ds = routing.get("domainStrategy", "")

ob_tags = [o.get("tag") for o in outbounds]
non_base_obs = [o for o in outbounds if o.get("tag") not in ("direct", "blocked", "api", "direct-loopback")]
proxy_inbs = [i for i in inbounds if i.get("tag") != "api" and i.get("protocol") != "dokodemo-door"]

print(f"[INFO] Inbounds  : {[(i.get('tag'), i.get('port'), i.get('protocol')) for i in proxy_inbs]}")
print(f"[INFO] Outbounds : {ob_tags}")

for i in proxy_inbs:
    sn = i.get("sniffing") or {}
    if not sn.get("enabled"):
        print(f"[FAIL] Inbound '{i.get('tag')}' (port {i.get('port')}) has sniffing DISABLED (domain routing & QUIC detection fail).")
    else:
        print(f"[PASS] Inbound '{i.get('tag')}' sniffing enabled.")

if ds == "IPOnDemand":
    print("[PASS] routing.domainStrategy is IPOnDemand.")
elif ds == "IPIfNonMatch":
    print("[FAIL] routing.domainStrategy is IPIfNonMatch (bypasses geoip:private/cn on relay servers; change to IPOnDemand).")
else:
    print(f"[WARN] routing.domainStrategy is '{ds or 'unset'}' (recommend IPOnDemand).")

has_p25 = any(r.get("outboundTag") == "blocked" and "25" in str(r.get("port", "")).split(",") for r in rules)
print("[PASS] Routing blocks outbound TCP 25 (SMTP)." if has_p25 else "[WARN] Routing does NOT block outbound port 25.")

has_google_direct = any(
    r.get("outboundTag") == "direct" and any("geosite:google" in str(d) for d in (r.get("domain") or []))
    for r in rules
)
if has_google_direct:
    if non_base_obs:
        print("[FAIL] CRITICAL LEAK: 'geosite:google -> direct' found on relay server! Hijacks stun.l.google.com (WebRTC leaks relay VPS IP).")
    else:
        print("[WARN] 'geosite:google -> direct' found. Narrow to dl.google.com/gvt1.com/gvt2.com so future landing relays do not leak WebRTC.")
else:
    print("[PASS] No broad 'geosite:google -> direct' STUN leak rule.")

if non_base_obs:
    routed_inbs = set()
    for r in rules:
        if r.get("outboundTag") in [o.get("tag") for o in non_base_obs]:
            for t in (r.get("inboundTag") or []):
                routed_inbs.add(t)
    for i in proxy_inbs:
        t = i.get("tag")
        if t not in routed_inbs:
            print(f"[WARN] Inbound '{t}' (port {i.get('port')}) is NOT routed to any landing outbound (falls back to '{ob_tags[0] if ob_tags else '?'}'). Verify if intentional.")
        else:
            print(f"[PASS] Inbound '{t}' is routed to landing outbound.")
    has_udp443_block = any(
        r.get("outboundTag") == "blocked" and "udp" in str(r.get("network", "")).lower() and "443" in str(r.get("port", ""))
        for r in rules
    )
    print("[PASS] Relay blocks UDP 443 (QUIC)." if has_udp443_block else "[WARN] Relay does not block UDP 443 (QUIC).")
PY
    else
      warn "python3 required to parse Xray JSON config."
    fi
  else
    info "No Xray / 3x-ui config.json found on this host."
  fi

  if [ -f /etc/sing-box/config.json ]; then
    info "Found sing-box config: /etc/sing-box/config.json"
    if have_cmd python3; then
      python3 - /etc/sing-box/config.json <<'PY'
import sys, json
with open(sys.argv[1], encoding="utf-8") as f:
    cfg = json.load(f)
rules = (cfg.get("route") or {}).get("rules") or []
has_p25 = any(r.get("action") == "reject" and (25 in (r.get("port") or []) if isinstance(r.get("port"), list) else r.get("port") == 25) for r in rules)
print("[PASS] sing-box blocks port 25." if has_p25 else "[WARN] sing-box does NOT block port 25.")
has_resolve = any(r.get("action") == "resolve" for r in rules)
print("[PASS] sing-box has explicit resolve action." if has_resolve else "[WARN] sing-box missing explicit resolve action before IP rules.")
PY
    fi
  fi
}

# ==============================================================================
# MODULE 3: Claude Code Telemetry Audit (OTLP 4317/4318, Datadog) & Cache Hygiene
# ==============================================================================
run_claude_clean() {
  echo ""
  printf "${C_BOLD}=== Claude Code Telemetry Audit & Local Cache Hygiene ===${C_RESET}\n"
  hr

  # 1. Check OTLP telemetry env vars (TCP 4317 gRPC / 4318 HTTP)
  local otlp_found=0
  for v in CLAUDE_CODE_ENABLE_TELEMETRY OTEL_EXPORTER_OTLP_ENDPOINT OTEL_EXPORTER_OTLP_METRICS_ENDPOINT OTEL_EXPORTER_OTLP_LOGS_ENDPOINT OTEL_METRICS_EXPORTER OTEL_LOGS_EXPORTER; do
    if [ -n "${!v:-}" ]; then
      warn "Env var set: ${v}=${!v} (OTLP custom telemetry often uses TCP 4317/4318)"
      otlp_found=1
    fi
  done
  if [ "$otlp_found" -eq 0 ]; then
    ok "No OTLP telemetry env vars active in current shell."
  fi

  # Check listening/outbound 4317/4318
  if have_cmd ss && ss -tunap 2>/dev/null | grep -qE ':(4317|4318)\b'; then
    warn "Active socket detected on OTLP port 4317/4318; inspect before running sensitive accounts."
  else
    ok "No active OTLP connections on ports 4317 / 4318."
  fi

  # 2. Harden ~/.claude/settings.json with CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1
  local claude_dir="${HOME}/.claude"
  local settings_file="${claude_dir}/settings.json"
  if have_cmd python3; then
    mkdir -p "$claude_dir"
    python3 - "$settings_file" <<'PY'
import sys, os, json, shutil, datetime

path = sys.argv[1]
data = {}
if os.path.exists(path):
    try:
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
    except Exception:
        ts = datetime.datetime.now().strftime("%Y%m%d_%H%M%S")
        shutil.copy2(path, f"{path}.bak.{ts}")
        data = {}

env = data.setdefault("env", {})
changed = False
for k in ("CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC", "DISABLE_TELEMETRY", "DISABLE_ERROR_REPORTING"):
    if env.get(k) != "1":
        env[k] = "1"
        changed = True
if env.get("CLAUDE_CODE_ENABLE_TELEMETRY") == "1":
    del env["CLAUDE_CODE_ENABLE_TELEMETRY"]
    changed = True

if changed or not os.path.exists(path):
    if os.path.exists(path):
        ts = datetime.datetime.now().strftime("%Y%m%d_%H%M%S")
        shutil.copy2(path, f"{path}.bak.{ts}")
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=2, ensure_ascii=False)
        f.write("\n")
    print(f"[PASS] Locked Claude non-essential traffic / Datadog / Statsig off in {path}")
else:
    print(f"[PASS] Claude telemetry already disabled in {path}")
PY
  else
    warn "python3 not found; add \"CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC\": \"1\" to ${settings_file} manually."
  fi

  # 3. Inspect or backup-reset cached auth/identity artifacts
  local claude_json="${HOME}/.claude.json"
  local ts
  ts=$(date +%Y%m%d_%H%M%S)
  if [ "$RESET_AUTH" -eq 1 ]; then
    if have_cmd pgrep && pgrep -if 'Claude\.app|claude-desktop' >/dev/null 2>&1; then
      warn "Claude Desktop appears to be running. Quit Claude completely first so it does not rewrite stale cache to disk."
    fi
    local backup_dir="${HOME}/.claude_backup_${ts}"
    mkdir -p "$backup_dir"
    if [ -f "$claude_json" ]; then
      cp -a "$claude_json" "${backup_dir}/dot_claude.json"
      if have_cmd python3; then
        python3 - "$claude_json" <<'PY'
import sys, json
p = sys.argv[1]
try:
    with open(p, encoding="utf-8") as f:
        d = json.load(f)
    for k in ("oauthAccount", "userID", "anonymousId", "cachedStatsigGates", "cachedGrowthBookFeatures"):
        d.pop(k, None)
    with open(p, "w", encoding="utf-8") as f:
        json.dump(d, f, indent=2, ensure_ascii=False)
    print(f"[PASS] Stripped cached account/device IDs from {p}")
except Exception as e:
    print(f"[WARN] Could not clean {p}: {e}")
PY
      fi
    fi
    for cache_sub in "statsig" "todos" "shell-snapshots" "debug" ".credentials.json"; do
      if [ -e "${claude_dir}/${cache_sub}" ]; then
        mv "${claude_dir}/${cache_sub}" "${backup_dir}/" 2>/dev/null || true
      fi
    done
    # macOS / Linux Desktop app cache & preferences
    for desk_dir in "${HOME}/Library/Application Support/Claude" "${HOME}/.config/Claude"; do
      if [ -d "$desk_dir" ]; then
        mv "$desk_dir" "${backup_dir}/Claude_Desktop_$(basename "$(dirname "$desk_dir")")" 2>/dev/null || true
        ok "Moved Claude Desktop cache out of ${desk_dir} -> ${backup_dir}/"
      fi
    done
    for mac_item in "${HOME}/Library/Caches/com.anthropic.claudefordesktop"* "${HOME}/Library/Preferences/com.anthropic.claudefordesktop"*.plist; do
      if [ -e "$mac_item" ]; then
        mv "$mac_item" "${backup_dir}/" 2>/dev/null || true
        ok "Moved macOS Claude cache/plist: ${mac_item} -> ${backup_dir}/"
      fi
    done
    ok "Backup of previous local state saved at: ${backup_dir}"
    info "Browser step: also clear Site Data & Cookies for claude.ai, anthropic.com, and clau.de before signing in."
  else
    if [ -f "$claude_json" ] || [ -d "${claude_dir}/statsig" ]; then
      info "Existing Claude Code local state found (~/.claude.json / statsig). If switching away from a banned account, run with: --clean --reset-auth"
    else
      ok "No residual Claude Code auth/statsig cache detected."
    fi
  fi
}

# ==============================================================================
# MODULE 4: Anti-Leak Client Rule & Claude IP-Drift Guard Generator
# ==============================================================================
run_generator() {
  mkdir -p "$GEN_OUT_DIR"
  echo ""
  printf "${C_BOLD}=== Generating Anti-Leak Templates in ${GEN_OUT_DIR} ===${C_RESET}\n"
  hr

  # 1. Mihomo / Clash Meta snippet
  cat > "${GEN_OUT_DIR}/mihomo_antileak_rules.yaml" <<'EOF'
# Merge into Mihomo / Clash Meta config
# Replace "RESIDENTIAL_PROXY" with your clean exit proxy group or node name.

ipv6: false

dns:
  enable: true
  ipv6: false
  enhanced-mode: fake-ip
  fake-ip-range: 198.18.0.1/16
  default-nameserver:
    - 223.5.5.5
    - 119.29.29.29
  nameserver:
    - https://1.1.1.1/dns-query
    - https://8.8.8.8/dns-query

rules:
  # 1. Block QUIC (UDP 443) so Meta/Chrome/Claude never bypass TCP proxy rules
  - AND,((NETWORK,UDP),(DST-PORT,443)),REJECT

  # 2. AI Suite (Claude / Claude Code incl. Datadog/Statsig/Sentry telemetry + OpenAI + Gemini)
  # Note: claude.ai and datadoghq.com are not in GFWList; lock all of them to ONE exit!
  - DOMAIN-SUFFIX,anthropic.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,claude.ai,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,claude.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,clau.de,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,claudeusercontent.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,datadoghq.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,statsig.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,sentry.io,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,openai.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,chatgpt.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,oaistatic.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,oaiusercontent.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,gemini.google.com,RESIDENTIAL_PROXY

  # 3. Social / Cross-Border Suite (Meta / Instagram / Threads / WhatsApp / TikTok)
  - DOMAIN-SUFFIX,meta.ai,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,meta.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,muse.ai,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,facebook.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,fbcdn.net,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,fbsbx.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,instagram.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,cdninstagram.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,threads.net,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,threads.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,whatsapp.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,whatsapp.net,RESIDENTIAL_PROXY
  - IP-ASN,32934,RESIDENTIAL_PROXY,no-resolve
  - DOMAIN-SUFFIX,tiktok.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,tiktokv.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,tiktokcdn.com,RESIDENTIAL_PROXY
EOF
  ok "Written: ${GEN_OUT_DIR}/mihomo_antileak_rules.yaml"

  # 2. v2rayNG / v2rayN Ruleset JSON (compatible with clipboard import, official custom_routing_white merged)
  cat > "${GEN_OUT_DIR}/v2rayng_antileak_rules.json" <<'EOF'
[
  {
    "remarks": "阻断udp443",
    "outboundTag": "block",
    "port": "443",
    "network": "udp",
    "enabled": true,
    "locked": false
  },
  {
    "remarks": "Claude(含Datadog/Statsig遥测)/AI/Meta/TikTok强制代理",
    "outboundTag": "proxy",
    "domain": [
      "domain:anthropic.com",
      "domain:claude.ai",
      "domain:claude.com",
      "domain:clau.de",
      "domain:claudeusercontent.com",
      "domain:datadoghq.com",
      "domain:statsig.com",
      "domain:sentry.io",
      "domain:openai.com",
      "domain:chatgpt.com",
      "domain:muse.ai",
      "domain:meta.ai",
      "domain:meta.com",
      "domain:facebook.com",
      "domain:fbcdn.net",
      "domain:fbsbx.com",
      "domain:fb.com",
      "domain:fb.me",
      "domain:instagram.com",
      "domain:cdninstagram.com",
      "domain:threads.net",
      "domain:threads.com",
      "domain:whatsapp.com",
      "domain:whatsapp.net",
      "domain:tiktok.com",
      "domain:tiktokv.com",
      "domain:tiktokcdn.com"
    ],
    "enabled": true,
    "locked": false
  },
  {
    "remarks": "代理Google",
    "outboundTag": "proxy",
    "domain": [
      "geosite:google"
    ],
    "enabled": true,
    "locked": false
  },
  {
    "remarks": "绕过局域网IP",
    "outboundTag": "direct",
    "ip": [
      "geoip:private"
    ],
    "enabled": true,
    "locked": false
  },
  {
    "remarks": "绕过局域网域名",
    "outboundTag": "direct",
    "domain": [
      "geosite:private"
    ],
    "enabled": true,
    "locked": false
  },
  {
    "remarks": "绕过中国公共DNSIP",
    "outboundTag": "direct",
    "ip": [
      "223.5.5.5",
      "223.6.6.6",
      "2400:3200::1",
      "2400:3200:baba::1",
      "119.29.29.29",
      "1.12.12.12",
      "120.53.53.53",
      "180.76.76.76",
      "114.114.114.114"
    ],
    "enabled": true,
    "locked": false
  },
  {
    "remarks": "绕过中国公共DNS域名",
    "outboundTag": "direct",
    "domain": [
      "domain:alidns.com",
      "domain:doh.pub",
      "domain:dot.pub",
      "domain:360.cn",
      "domain:onedns.net"
    ],
    "enabled": true,
    "locked": false
  },
  {
    "remarks": "绕过中国IP",
    "outboundTag": "direct",
    "ip": [
      "geoip:cn"
    ],
    "enabled": true,
    "locked": false
  },
  {
    "remarks": "绕过中国域名",
    "outboundTag": "direct",
    "domain": [
      "geosite:cn"
    ],
    "enabled": true,
    "locked": false
  }
]
EOF
  ok "Written: ${GEN_OUT_DIR}/v2rayng_antileak_rules.json"

  # 3. Shadowrocket snippet
  cat > "${GEN_OUT_DIR}/shadowrocket_antileak.conf" <<'EOF'
# Append to Shadowrocket [Rule] section (above FINAL)
# In Shadowrocket default.conf [General]: ipv6 = false, dns-server = 1.1.1.1, 8.8.8.8

AND,((PROTOCOL,UDP),(DEST-PORT,443)),REJECT

# AI & Telemetry Suite
DOMAIN-SUFFIX,anthropic.com,PROXY
DOMAIN-SUFFIX,claude.ai,PROXY
DOMAIN-SUFFIX,claude.com,PROXY
DOMAIN-SUFFIX,clau.de,PROXY
DOMAIN-SUFFIX,claudeusercontent.com,PROXY
DOMAIN-SUFFIX,datadoghq.com,PROXY
DOMAIN-SUFFIX,statsig.com,PROXY
DOMAIN-SUFFIX,sentry.io,PROXY
DOMAIN-SUFFIX,openai.com,PROXY
DOMAIN-SUFFIX,chatgpt.com,PROXY

# Meta / Social Suite
DOMAIN-SUFFIX,meta.ai,PROXY
DOMAIN-SUFFIX,meta.com,PROXY
DOMAIN-SUFFIX,facebook.com,PROXY
DOMAIN-SUFFIX,fbcdn.net,PROXY
DOMAIN-SUFFIX,instagram.com,PROXY
DOMAIN-SUFFIX,cdninstagram.com,PROXY
DOMAIN-SUFFIX,threads.net,PROXY
DOMAIN-SUFFIX,whatsapp.com,PROXY
IP-ASN,32934,PROXY,no-resolve
DOMAIN-SUFFIX,tiktok.com,PROXY
DOMAIN-SUFFIX,tiktokv.com,PROXY
EOF
  ok "Written: ${GEN_OUT_DIR}/shadowrocket_antileak.conf"

  # 4. Claude Code Pre-Flight IP Drift Guard Script
  cat > "${GEN_OUT_DIR}/claude-ip-guard.sh" <<'EOF'
#!/usr/bin/env bash
# Claude Code Pre-Flight IP Drift Guard
# Locks your expected clean exit IP so Claude Code never sends traffic
# from a rotated/CN IP if your proxy drops or switches nodes.
#
# Usage:
#   chmod +x claude-ip-guard.sh
#   ./claude-ip-guard.sh --lock
#   ./claude-ip-guard.sh

set -euo pipefail
STATE_FILE="${HOME}/.claude_expected_ip"
CUR_IP=$(curl -4 -sS --max-time 6 https://api.ipify.org | tr -d '[:space:]')

if [ -z "$CUR_IP" ]; then
  echo "[BLOCKED] Cannot detect current outbound IPv4." >&2
  exit 1
fi

if [ "${1:-}" = "--lock" ]; then
  printf "%s\n" "$CUR_IP" > "$STATE_FILE"
  echo "[OK] Locked expected Claude exit IP: ${CUR_IP} (${STATE_FILE})"
  exit 0
fi

if [ ! -f "$STATE_FILE" ]; then
  echo "[WARN] No baseline IP locked yet. Run: $0 --lock (current IP: ${CUR_IP})" >&2
  exit 1
fi

EXP_IP=$(tr -d '[:space:]' < "$STATE_FILE")
if [ "$CUR_IP" != "$EXP_IP" ]; then
  echo "[BLOCKED] Exit IP drift detected! Expected=${EXP_IP}, Current=${CUR_IP}" >&2
  echo "[BLOCKED] Aborting to prevent split-IP telemetry or sudden IP jump." >&2
  exit 2
fi

echo "[OK] Exit IP verified: ${CUR_IP}"
EOF
  chmod +x "${GEN_OUT_DIR}/claude-ip-guard.sh"
  ok "Written: ${GEN_OUT_DIR}/claude-ip-guard.sh"

  echo ""
  info "Browser WebRTC hardening (Chrome/Edge): install 'WebRTC Protect' and select 'Disable non-proxied UDP'."
}

show_menu() {
  echo ""
  printf "${C_BOLD}============================================================${C_RESET}\n"
  printf "${C_CYAN}  猫e/acc (CatEacc)${C_RESET} ${C_DIM}· vps-ip-check v${VERSION}${C_RESET}\n"
  printf "${C_CYAN}  Channel:${C_RESET} https://t.me/CatCryptoMaster\n"
  printf "${C_BOLD}============================================================${C_RESET}\n"
  echo "  1) Outbound IP Info & Platform Reachability Probe"
  echo "  2) Relay VPS Config Leak Audit (3x-ui / Xray / sing-box)"
  echo "  3) Claude Telemetry Audit (OTLP 4317/4318 + Datadog) & Settings Lock"
  echo "  4) Reset Cached Claude Login/Device State (Backup + Clear for Account Switch)"
  echo "  5) Generate Anti-Leak Client Rules (v2rayNG/Mihomo/Shadowrocket) & IP Guard"
  echo "  6) Run Full Audit (1 + 2 + 3)"
  echo "  0) Exit"
  hr
  read -r -p "Select [0-6]: " choice || exit 0
  case "$choice" in
    1) run_ip_audit ;;
    2) run_relay_audit ;;
    3) run_claude_clean ;;
    4) RESET_AUTH=1; run_claude_clean ;;
    5) run_generator ;;
    6) run_ip_audit; run_relay_audit; run_claude_clean ;;
    0) exit 0 ;;
    *) echo "Invalid selection." ;;
  esac
}

case "$MODE" in
  ip)    run_ip_audit ;;
  relay) run_relay_audit ;;
  clean) run_claude_clean ;;
  gen)   run_generator ;;
  all)   run_ip_audit; run_relay_audit; run_claude_clean ;;
  menu)  show_menu ;;
esac

echo ""
printf -- "${C_CYAN}  本工具由 猫e/acc (CatEacc) 维护提供${C_RESET}\n"
printf -- "${C_CYAN}  TG 频道:${C_RESET} https://t.me/CatCryptoMaster\n"
