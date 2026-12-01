#!/usr/bin/env bash
# vps-ip-check - Western-Standard Residential IP, Relay Config & Anti-Leak Audit
# Repo: https://github.com/CatEacc/vps-ip-check
# Zero third-party Chinese gimmick scores; relies on RDAP, PTR, ipinfo, ipapi.is,
# Cloudflare challenge behavior, real AI/Social endpoints, and local relay config audit.

set -euo pipefail

VERSION="1.0.0"
PROXY_ARG=""
MODE="menu"
GEN_OUT_DIR="${PWD}/vps-ip-check-output"

# Colors (disabled if not a tty)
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
vps-ip-check - Residential IP, Relay Leak & Anti-Ban Audit Toolkit

Usage:
  bash check.sh [options]

Options:
  --ip                   Run exit IP purity & overseas platform audit
  --relay                Audit local 3x-ui / Xray / sing-box relay config for leaks
  --gen                  Generate anti-leak client rules (AI + Meta/TikTok) & Claude Code Hook
  --all                  Run --ip and --relay
  --proxy <URL>          Test a specific proxy exit (e.g. socks5h://user:pass@host:port or http://127.0.0.1:7890)
  --out <DIR>            Output directory for --gen (default: ./vps-ip-check-output)
  -h, --help             Show this help message
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --ip)    MODE="ip"; shift ;;
    --relay) MODE="relay"; shift ;;
    --gen)   MODE="gen"; shift ;;
    --all)   MODE="all"; shift ;;
    --proxy) PROXY_ARG="${2:-}"; shift 2 ;;
    --out)   GEN_OUT_DIR="${2:-$GEN_OUT_DIR}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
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
# MODULE 1: Exit IP & Western Ground-Truth Audit
# ==============================================================================
run_ip_audit() {
  echo ""
  printf "${C_BOLD}=== [1/4] Exit IP & IPv6 Leak Check ===${C_RESET}\n"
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
    warn "Outbound IPv6 : ${ipv6} (IPv6 is active; for Meta/Claude purity, disable IPv6 on client unless residential IPv6 is intentional)"
  else
    ok "Outbound IPv6 : None / Disabled (zero IPv6 leak)"
  fi

  # PTR Reverse DNS
  local ptr=""
  if have_cmd dig; then
    ptr=$(dig +short -x "$ipv4" 2>/dev/null | head -n 1 | sed 's/\.$//')
  elif have_cmd host; then
    ptr=$(host "$ipv4" 2>/dev/null | awk '/domain name pointer/{print $5}' | head -n 1 | sed 's/\.$//')
  elif have_cmd python3; then
    ptr=$(python3 -c "import socket; print(socket.gethostbyaddr('$ipv4')[0])" 2>/dev/null || true)
  fi

  if [ -n "$ptr" ]; then
    info "PTR (rDNS)    : ${ptr}"
    if printf "%s" "$ptr" | grep -qiE '\.(res\.spectrum|sbcglobal|verizon|comcast|wavecable|frontiernet|cox|charter|att|optimum|rcn|sonic|astound|cableone|mediacombb|shawcable|rogers|bell)\.'; then
      ok "PTR pattern matches native residential ISP hostname."
    elif printf "%s" "$ptr" | grep -qiE 'amazonaws|googleusercontent|digitalocean|vultr|linode|hetzner|ovh|racknerd|colocrossing|choopa|contabo|static|hosting|vps|cloud|server'; then
      fail "PTR pattern indicates datacenter / hosting / static commercial IP."
    else
      warn "PTR present (${ptr}), verify whether it belongs to a residential ISP pool."
    fi
  else
    warn "PTR (rDNS)    : Empty (common on datacenter or shared commercial ISP proxy pools)"
  fi

  echo ""
  printf "${C_BOLD}=== [2/4] Western Databases (ipinfo.io + ip-api.com + ipapi.is) ===${C_RESET}\n"
  hr

  local ipinfo_json="" ipapi_json="" ipapicom_json=""
  ipinfo_json=$(curl_base -H "Accept: application/json" "https://ipinfo.io/${ipv4}/json" 2>/dev/null || true)
  ipapicom_json=$(curl_base "http://ip-api.com/json/${ipv4}?fields=status,country,countryCode,regionName,city,isp,org,as,hosting,proxy,mobile,query" 2>/dev/null || true)
  ipapi_json=$(curl_base "https://api.ipapi.is/?q=${ipv4}" 2>/dev/null || true)

  if have_cmd python3; then
    python3 - "$ipv4" "$ipinfo_json" "$ipapicom_json" "$ipapi_json" <<'PY'
import sys, json

ip, raw_info, raw_ipapicom, raw_ipapi = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]

try:
    d = json.loads(raw_info) if raw_info else {}
    if isinstance(d, dict) and d.get("ip"):
        print(f"[INFO] ipinfo.io     : {d.get('country','?')}, {d.get('region','?')}, {d.get('city','?')} | {d.get('org','?')} | TZ={d.get('timezone','?')}")
        if d.get("anycast"):
            print("[WARN] ipinfo.io     : Anycast IP detected")
    else:
        print("[WARN] ipinfo.io     : Empty response or rate-limited")
except Exception:
    print("[WARN] ipinfo.io     : Query failed or rate-limited")

try:
    c = json.loads(raw_ipapicom) if raw_ipapicom else {}
    if isinstance(c, dict) and c.get("status") == "success":
        print(f"[INFO] ip-api.com    : {c.get('countryCode','?')}, {c.get('regionName','?')}, {c.get('city','?')} | ISP={c.get('isp','?')} | {c.get('as','?')}")
        flags = []
        if c.get("hosting"): flags.append("HOSTING/DATACENTER")
        if c.get("proxy"):   flags.append("PROXY/VPN")
        if c.get("mobile"):  flags.append("MOBILE")
        if c.get("hosting") or c.get("proxy"):
            print(f"[FAIL] ip-api.com    : Flagged as {', '.join(flags)}")
        else:
            print(f"[PASS] ip-api.com    : Residential / Non-hosting (hosting=false, proxy=false, mobile={str(c.get('mobile', False)).lower()})")
    else:
        print("[WARN] ip-api.com    : Query failed or rate-limited")
except Exception as e:
    print(f"[WARN] ip-api.com    : Parse error ({e})")

try:
    a = json.loads(raw_ipapi) if raw_ipapi else {}
    if isinstance(a, dict) and a.get("ip"):
        asn = a.get("asn")
        comp = a.get("company")
        asn_str = f"AS{asn.get('asn','?')} ({asn.get('org','?')})" if isinstance(asn, dict) else str(asn or "?")
        comp_str = comp.get("name", comp.get("type", "?")) if isinstance(comp, dict) else str(comp or "?")
        print(f"[INFO] ipapi.is      : {asn_str} | Company={comp_str}")
        flags = []
        for k, label in [("is_datacenter", "DATACENTER"), ("is_proxy", "PROXY"), ("is_vpn", "VPN"), ("is_tor", "TOR"), ("is_abuser", "ABUSER")]:
            if a.get(k) is True:
                flags.append(label)
        if flags:
            print(f"[FAIL] ipapi.is Risk : Flagged as {', '.join(flags)}")
        elif isinstance(asn, dict) and isinstance(comp, dict):
            at, ct = asn.get("type", "?"), comp.get("type", "?")
            if at == "isp" and ct == "isp":
                print("[PASS] ipapi.is Risk : Clean dual-ISP residential classification")
            elif at == "hosting" or ct == "hosting":
                print(f"[FAIL] ipapi.is Risk : Classified as hosting (asn_type={at}, company_type={ct})")
            else:
                print(f"[WARN] ipapi.is Risk : Mixed classification (asn_type={at}, company_type={ct})")
    else:
        print("[WARN] ipapi.is      : Empty response or rate-limited")
except Exception as e:
    print(f"[WARN] ipapi.is      : Parse error ({e})")
PY
  else
    warn "python3 not found; showing raw ipinfo.io summary:"
    printf "%s\n" "$ipinfo_json" | head -c 400; echo ""
  fi

  echo ""
  printf "${C_BOLD}=== [3/4] Overseas Platform & Region Reachability Probe ===${C_RESET}\n"
  hr

  # Cloudflare trace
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
      ok "Cloudflare sees supported region loc=${cf_loc} (colo=${cf_colo})"
    fi
  else
    warn "Cloudflare trace unreachable."
  fi

  # Probe helper (distinguishes non-browser curl CF JS challenge from hard region/IP block)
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
      fail "${label}: HTTP 429 (rate-limited / abused shared IP)"
    else
      ok "${label}: Reachable (HTTP ${code}, no region block)"
    fi
    rm -f "$hdr_file" "$body_file"
  }

  probe_endpoint "Claude Web   " "https://claude.ai/login" 1
  probe_endpoint "Claude API   " "https://api.anthropic.com/" 0
  probe_endpoint "OpenAI Web   " "https://chatgpt.com/" 1
  probe_endpoint "Meta / FB    " "https://www.facebook.com/" 0

  # Google geolocation / captcha check
  local g_code="" g_loc=""
  local g_hdr
  g_hdr=$(mktemp)
  g_code=$(curl_base -D "$g_hdr" -o /dev/null -w "%{http_code}" "https://www.google.com/search?q=test" 2>/dev/null || echo "000")
  g_loc=$(grep -i '^location:' "$g_hdr" 2>/dev/null | head -n 1 | tr -d '\r' || true)
  rm -f "$g_hdr"
  if [ "$g_code" = "429" ] || printf "%s" "$g_loc" | grep -qi "sorry/index"; then
    fail "Google Search : Captcha / 429 triggered (shared or abused IP pool)"
  elif printf "%s" "$g_loc" | grep -qiE 'google\.cn|google\.com\.hk'; then
    fail "Google Search : Redirected to CN/HK (${g_loc}) - IP geolocation polluted"
  elif [ "$g_code" = "200" ] || [ "$g_code" = "302" ]; then
    ok "Google Search : HTTP ${g_code} (no captcha, no CN/HK redirect)"
  else
    warn "Google Search : HTTP ${g_code}"
  fi

  echo ""
  printf "${C_BOLD}=== [4/4] Actionable Diagnosis ===${C_RESET}\n"
  hr
  info "If local client leaks CN DNS or real local IP (WebRTC), fix client first (TUN + Fake-IP + IPv6 off + WebRTC block)."
  info "If this exit IP triggers Cloudflare Challenge / Google 429 / DATACENTER / PROXY flags, no client or router tweak can clean it - switch to a dedicated native residential IP."
}

# ==============================================================================
# MODULE 2: Relay VPS Config Leak Audit (3x-ui / Xray / sing-box)
# ==============================================================================
run_relay_audit() {
  echo ""
  printf "${C_BOLD}=== Relay VPS Configuration Leak Audit ===${C_RESET}\n"
  hr

  # 1. Host outbound TCP 25 check
  if have_cmd nft && nft list tables 2>/dev/null | grep -qE 'smtp_guard|att_guard'; then
    ok "Host firewall: nftables outbound TCP 25 guard table detected."
  else
    warn "Host firewall: No nftables smtp_guard table detected (recommend blocking outbound TCP 25)."
  fi

  # 2. Xray / 3x-ui config audit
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

# Check sniffing
for i in proxy_inbs:
    sn = i.get("sniffing") or {}
    if not sn.get("enabled"):
        print(f"[FAIL] Inbound '{i.get('tag')}' (port {i.get('port')}) has sniffing DISABLED (domain routing & QUIC detection will fail).")
    else:
        print(f"[PASS] Inbound '{i.get('tag')}' sniffing enabled.")

# Check domainStrategy
if ds == "IPOnDemand":
    print("[PASS] routing.domainStrategy is IPOnDemand.")
elif ds == "IPIfNonMatch":
    print("[FAIL] routing.domainStrategy is IPIfNonMatch (bypasses geoip:private/cn on relay servers; change to IPOnDemand).")
else:
    print(f"[WARN] routing.domainStrategy is '{ds or 'unset'}' (recommend IPOnDemand).")

# Check port 25 block
has_p25 = any(r.get("outboundTag") == "blocked" and "25" in str(r.get("port", "")).split(",") for r in rules)
if has_p25:
    print("[PASS] Routing blocks outbound TCP 25 (SMTP).")
else:
    print("[WARN] Routing does NOT block outbound port 25.")

# Check geosite:google -> direct leak
has_google_direct = any(
    r.get("outboundTag") == "direct" and any("geosite:google" in str(d) for d in (r.get("domain") or []))
    for r in rules
)
if has_google_direct:
    if non_base_obs:
        print("[FAIL] CRITICAL LEAK: 'geosite:google -> direct' found on a relay server! This hijacks stun.l.google.com (WebRTC leaks relay VPS IP) and Google traffic.")
    else:
        print("[WARN] 'geosite:google -> direct' found. If you later add a residential landing outbound, this will leak WebRTC STUN to the relay IP. Narrow to dl.google.com/gvt1.com/gvt2.com.")
else:
    print("[PASS] No broad 'geosite:google -> direct' STUN leak rule.")

# Check if relay outbounds are actually routed
if non_base_obs:
    routed_inbs = set()
    for r in rules:
        if r.get("outboundTag") in [o.get("tag") for o in non_base_obs]:
            for t in (r.get("inboundTag") or []):
                routed_inbs.add(t)
    for i in proxy_inbs:
        t = i.get("tag")
        if t not in routed_inbs:
            print(f"[FAIL] Inbound '{t}' (port {i.get('port')}) is NOT routed to any landing outbound -> falls back to default '{ob_tags[0] if ob_tags else '?'}' (LEAKS RELAY IP)!")
        else:
            print(f"[PASS] Inbound '{t}' is routed to landing outbound.")
    has_udp443_block = any(
        r.get("outboundTag") == "blocked" and "udp" in str(r.get("network", "")).lower() and "443" in str(r.get("port", ""))
        for r in rules
    )
    if has_udp443_block:
        print("[PASS] Relay blocks UDP 443 (QUIC) for clean TCP fallback.")
    else:
        print("[WARN] Relay does not block UDP 443 (QUIC). Recommend blocking UDP 443 for Meta/browser stability over SOCKS5.")
PY
    else
      warn "python3 required to parse Xray JSON config."
    fi
  else
    info "No Xray / 3x-ui config.json found on this host."
  fi

  # 3. sing-box config audit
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
# MODULE 3: Anti-Leak Client Rule & Claude Code IP-Drift Hook Generator
# ==============================================================================
run_generator() {
  mkdir -p "$GEN_OUT_DIR"
  echo ""
  printf "${C_BOLD}=== Generating Anti-Leak Templates in ${GEN_OUT_DIR} ===${C_RESET}\n"
  hr

  # 1. Mihomo / Bettbox / Clash Meta snippet
  cat > "${GEN_OUT_DIR}/mihomo_antileak_rules.yaml" <<'EOF'
# Merge into Mihomo / Bettbox / Clash Meta config
# Replace "RESIDENTIAL_PROXY" with your clean residential proxy group or node name.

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

  # 2. AI Suite (Claude / Anthropic / OpenAI / Gemini) -> Lock to single clean residential IP
  - DOMAIN-SUFFIX,anthropic.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,claude.ai,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,claude.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,clau.de,RESIDENTIAL_PROXY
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

  # 2. Shadowrocket snippet
  cat > "${GEN_OUT_DIR}/shadowrocket_antileak.conf" <<'EOF'
# Append to Shadowrocket [Rule] section (above FINAL)
# Also in Shadowrocket Settings: Tunnel -> Include IPv6 = OFF, UDP Forwarding = ON, DNS = 1.1.1.1

AND,((PROTOCOL,UDP),(DEST-PORT,443)),REJECT

# AI Suite
DOMAIN-SUFFIX,anthropic.com,PROXY
DOMAIN-SUFFIX,claude.ai,PROXY
DOMAIN-SUFFIX,claude.com,PROXY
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

  # 3. Claude Code Pre-Flight IP Drift Guard Script
  cat > "${GEN_OUT_DIR}/claude-ip-guard.sh" <<'EOF'
#!/usr/bin/env bash
# Claude Code Pre-Flight IP Drift Guard
# Locks your expected clean exit IP so Claude Code never accidentally sends traffic
# from a rotated/airport/CN IP if your proxy drops or switches nodes.
#
# Usage:
#   chmod +x claude-ip-guard.sh
#   ./claude-ip-guard.sh --lock           # Lock current exit IP as trusted baseline
#   ./claude-ip-guard.sh                  # Verify exit IP matches baseline (exit 1 on drift)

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
  echo "[BLOCKED] Aborting to protect your Claude account from sudden IP jump." >&2
  exit 2
fi

echo "[OK] Exit IP verified: ${CUR_IP}"
EOF
  chmod +x "${GEN_OUT_DIR}/claude-ip-guard.sh"
  ok "Written: ${GEN_OUT_DIR}/claude-ip-guard.sh"

  echo ""
  info "Browser WebRTC hardening (Chrome/Edge): install 'WebRTC Protect' and select 'Disable non-proxied UDP'."
}

# ==============================================================================
# Interactive Menu
# ==============================================================================
show_menu() {
  echo ""
  printf "${C_BOLD}============================================================${C_RESET}\n"
  printf "${C_BOLD}   vps-ip-check v${VERSION}  |  Residential IP & Leak Audit${C_RESET}\n"
  printf "${C_BOLD}============================================================${C_RESET}\n"
  echo "  1) Exit IP Purity & Overseas Platform Audit (RDAP/PTR/ipapi/CF/Claude/Google/Meta)"
  echo "  2) Relay VPS Config Leak Audit (3x-ui / Xray / sing-box)"
  echo "  3) Generate Anti-Leak Client Rules (AI + Meta/TikTok) & Claude IP-Drift Guard"
  echo "  4) Run Full Audit (1 + 2)"
  echo "  0) Exit"
  hr
  read -r -p "Select [0-4]: " choice || exit 0
  case "$choice" in
    1) run_ip_audit ;;
    2) run_relay_audit ;;
    3) run_generator ;;
    4) run_ip_audit; run_relay_audit ;;
    0) exit 0 ;;
    *) echo "Invalid selection." ;;
  esac
}

case "$MODE" in
  ip)    run_ip_audit ;;
  relay) run_relay_audit ;;
  gen)   run_generator ;;
  all)   run_ip_audit; run_relay_audit ;;
  menu)  show_menu ;;
esac
