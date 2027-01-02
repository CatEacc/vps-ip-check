#!/usr/bin/env bash
# ==============================================================================
# 猫e/acc (CatEacc) · 网络环境体检、中转防漏审计与 Claude 遥测/缓存净化工具
# Repo    : https://github.com/CatEacc/vps-ip-check
# Channel : https://t.me/CatCryptoMaster
# 基于海外原生数据库 (IPinfo / IP2Location / RIR RDAP / ip-api / ipapi.is / PTR)
# ==============================================================================

set -euo pipefail

VERSION="v1.2.0"
PROXY_ARG=""
MODE="menu"
RESET_AUTH=0
GEN_OUT_DIR="${PWD}/vps-ip-check-output"

# 256 色丝滑渐变配色（与 vps-xray-runbook / vps-singbox-runbook 保持一致）
if [ -t 1 ]; then
  ESC="$(printf '\033')"
  R="${ESC}[0m"
  B="${ESC}[1m"
  SKY="${ESC}[38;5;39m"
  CYAN="${ESC}[38;5;51m"
  GREEN="${ESC}[38;5;46m"
  YELLOW="${ESC}[38;5;220m"
  ORANGE="${ESC}[38;5;208m"
  PINK="${ESC}[38;5;205m"
  RED="${ESC}[38;5;196m"
  WHITE="${ESC}[1;97m"
  DIM="${ESC}[38;5;245m"
else
  ESC="" R="" B="" SKY="" CYAN="" GREEN="" YELLOW="" ORANGE="" PINK="" RED="" WHITE="" DIM=""
fi

ok()   { printf -- "  ${GREEN}[通过]${R} %s\n" "$*"; }
warn() { printf -- "  ${YELLOW}[注意]${R} %s\n" "$*"; }
fail() { printf -- "  ${RED}[异常]${R} %s\n" "$*"; }
info() { printf -- "  ${CYAN}[信息]${R} %s\n" "$*"; }
hr()   { printf -- "  ${GREEN}──────────────────────────────────────────────────────────${R}\n"; }

print_cateacc_logo() {
  if [ -z "$ESC" ]; then
    cat <<'BANNER'
     ______      __  ______               
    / ____/___ _/ /_/ ____/___ ___________
   / /   / __ `/ __/ __/ / __ `/ ___/ ___/
  / /___/ /_/ / /_/ /___/ /_/ / /__/ /__  
  \____/\__,_/\__/_____/\__,_/\___/\___/  
BANNER
    return
  fi
  awk -v stops="103,232,249;56,189,248;59,130,246;244,63,94;251,146,60;253,224,71" -v esc="$ESC" -v rs="$R" -v bd="$B" '
  BEGIN {
    n = split(stops, arr, ";")
    for (i = 1; i <= n; i++) {
      split(arr[i], rgb, ",")
      sr[i] = rgb[1]; sg[i] = rgb[2]; sb[i] = rgb[3]
    }
  }
  {
    line = $0
    len = length(line)
    printf "  %s", bd
    for (j = 1; j <= len; j++) {
      ch = substr(line, j, 1)
      if (ch == " ") { printf " "; continue }
      t = (j - 1) / 41.0
      if (t > 1) t = 1
      pos = t * (n - 1) + 1
      idx = int(pos)
      if (idx >= n) idx = n - 1
      f = pos - idx
      r = int(sr[idx] + (sr[idx+1] - sr[idx]) * f + 0.5)
      g = int(sg[idx] + (sg[idx+1] - sg[idx]) * f + 0.5)
      b = int(sb[idx] + (sb[idx+1] - sb[idx]) * f + 0.5)
      printf "%s[38;2;%d;%d;%dm%s", esc, r, g, b, ch
    }
    printf "%s\n", rs
  }
  ' <<'BANNER'
   ______      __  ______               
  / ____/___ _/ /_/ ____/___ ___________
 / /   / __ `/ __/ __/ / __ `/ ___/ ___/
/ /___/ /_/ / /_/ /___/ /_/ / /__/ /__  
\____/\__,_/\__/_____/\__,_/\___/\___/  
BANNER
}

usage() {
  cat <<'EOF'
猫e/acc (CatEacc) - 网络防漏体检、中转审计与 Claude 遥测/缓存净化工具

用法:
  bash check.sh [参数]

参数说明:
  --ip                   海外 6 大原生库出口体检与平台可达性探测
  --relay                审计本机 3x-ui / Xray / sing-box 中转配置是否漏流
  --clean                排查 OTLP (4317/4318) 遥测并锁死关闭 Claude 非必要上报
  --reset-auth           配合 --clean 使用: 换号前备份并清理桌面端/CLI 旧号残留缓存
  --gen                  一键生成 v2rayNG / Mihomo / Shadowrocket 防漏规则与 IP 漂移守卫
  --all                  依次执行 --ip + --relay + --clean
  --proxy <URL>          通过指定代理检测出口 (例: socks5h://user:pass@ip:port)
  --out <DIR>            指定 --gen 输出目录 (默认: ./vps-ip-check-output)
  -h, --help             显示帮助信息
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
    --proxy)
      if [ $# -lt 2 ] || [ -z "${2:-}" ]; then
        echo "错误: --proxy 缺少参数，例如 --proxy socks5h://127.0.0.1:10808" >&2
        usage; exit 1
      fi
      PROXY_ARG="$2"
      if [[ "$PROXY_ARG" == socks5://* ]]; then
        PROXY_ARG="socks5h://${PROXY_ARG#socks5://}"
      fi
      shift 2 ;;
    --out)
      if [ $# -lt 2 ] || [ -z "${2:-}" ]; then
        echo "错误: --out 缺少输出目录参数" >&2
        usage; exit 1
      fi
      GEN_OUT_DIR="$2"; shift 2 ;;
    -h|--help)    usage; exit 0 ;;
    *) echo "未知参数: $1"; usage; exit 1 ;;
  esac
done

have_cmd() { command -v "$1" >/dev/null 2>&1; }

has_env_proxy() {
  [ -n "${HTTP_PROXY:-}${HTTPS_PROXY:-}${ALL_PROXY:-}${http_proxy:-}${https_proxy:-}${all_proxy:-}" ]
}

is_valid_ipv4() {
  local ip="${1:-}"
  [[ "$ip" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]] || return 1
  local IFS='.'
  local -a octets=($ip)
  local o
  for o in "${octets[@]}"; do
    [ "$o" -ge 0 ] 2>/dev/null && [ "$o" -le 255 ] 2>/dev/null || return 1
  done
  return 0
}

is_valid_ipv6() {
  local ip="${1:-}"
  [ -n "$ip" ] || return 1
  [[ "$ip" == *:* ]] || return 1
  [[ "$ip" =~ ^[0-9a-fA-F:.]+$ ]] || return 1
  if have_cmd python3; then
    python3 -c 'import ipaddress,sys; sys.exit(0 if ipaddress.ip_address(sys.argv[1]).version == 6 else 1)' "$ip" >/dev/null 2>&1
    return $?
  fi
  [ "${#ip}" -le 39 ] && [[ "$ip" =~ :.*: ]]
}

escape_curl_cfg() {
  local s="$1"
  s=$(printf '%s' "$s" | tr -d '\r\n')
  s="${s//\\/\\\\}"
  s="${s//\"/\\\"}"
  printf '%s' "$s"
}

urlencode_str() {
  local raw
  raw=$(printf '%s' "$1" | tr -d '[:space:]\r\n')
  if have_cmd python3; then
    python3 -c 'import sys,urllib.parse; print(urllib.parse.quote(sys.argv[1], safe=""))' "$raw"
  else
    printf '%s' "$raw" | sed 's/%/%25/g; s/&/%26/g; s/=/%3D/g; s/+/%2B/g; s/#/%23/g; s/?/%3F/g; s/"/%22/g; s/\\/%5C/g'
  fi
}

curl_base() {
  local ua="Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"
  local cfg_url=""
  local args=()
  while [ $# -gt 0 ]; do
    if [ "$1" = "--cfg-url" ] && [ $# -ge 2 ]; then
      cfg_url="$2"
      shift 2
    else
      args+=("$1")
      shift
    fi
  done
  if [ -n "$PROXY_ARG" ] || [ -n "$cfg_url" ]; then
    local cfg_lines=""
    if [ -n "$PROXY_ARG" ]; then
      cfg_lines+="noproxy = \"\""$'\n'
      cfg_lines+="proxy = \"$(escape_curl_cfg "$PROXY_ARG")\""$'\n'
    fi
    if [ -n "$cfg_url" ]; then
      cfg_lines+="url = \"$(escape_curl_cfg "$cfg_url")\""$'\n'
    fi
    case "$(uname -s 2>/dev/null || true)" in
      MINGW*|MSYS*|CYGWIN*)
        local tmp_cfg rc=0
        tmp_cfg=$(umask 077 && mktemp)
        printf '%s' "$cfg_lines" > "$tmp_cfg"
        if [ -n "$PROXY_ARG" ]; then
          NO_PROXY="" no_proxy="" curl -q -sS --max-time 10 -A "$ua" -K "$tmp_cfg" "${args[@]}" || rc=$?
        else
          curl -sS --max-time 10 -A "$ua" -K "$tmp_cfg" "${args[@]}" || rc=$?
        fi
        rm -f "$tmp_cfg"
        return "$rc"
        ;;
      *)
        if [ -n "$PROXY_ARG" ]; then
          printf '%s' "$cfg_lines" | NO_PROXY="" no_proxy="" curl -q -sS --max-time 10 -A "$ua" -K - "${args[@]}"
        else
          printf '%s' "$cfg_lines" | curl -sS --max-time 10 -A "$ua" -K - "${args[@]}"
        fi
        ;;
    esac
  else
    curl -sS --max-time 10 -A "$ua" "${args[@]}"
  fi
}

# ==============================================================================
# 模块 1：出口 IP 原生属性 & 海外平台真实可达性检测
# ==============================================================================
run_ip_audit() {
  echo ""
  printf -- "  ${WHITE}[1/4] 出口 IPv4 / IPv6 与 PTR 反向解析${R}\n"
  hr

  local ipv4="" ipv6="" in_proxy_mode=0
  if [ -n "$PROXY_ARG" ] || has_env_proxy; then
    in_proxy_mode=1
  fi
  if [ "$in_proxy_mode" -eq 1 ]; then
    ipv4=$(curl_base -f https://api.ipify.org 2>/dev/null | tr -d '[:space:]' || true)
    is_valid_ipv4 "$ipv4" || ipv4=""
    if [ -z "$ipv4" ]; then
      ipv4=$(curl_base -f https://api4.ipify.org 2>/dev/null | tr -d '[:space:]' || true)
      is_valid_ipv4 "$ipv4" || ipv4=""
    fi
    if [ -z "$ipv4" ]; then
      ipv4=$(curl_base -f https://ipv4.icanhazip.com 2>/dev/null | tr -d '[:space:]' || true)
      is_valid_ipv4 "$ipv4" || ipv4=""
    fi
    ipv6=$(curl_base -f https://api6.ipify.org 2>/dev/null | tr -d '[:space:]' || true)
  else
    ipv4=$(curl_base -f -4 https://api.ipify.org 2>/dev/null | tr -d '[:space:]' || true)
    is_valid_ipv4 "$ipv4" || ipv4=""
    if [ -z "$ipv4" ]; then
      ipv4=$(curl_base -f -4 https://api4.ipify.org 2>/dev/null | tr -d '[:space:]' || true)
      is_valid_ipv4 "$ipv4" || ipv4=""
    fi
    if [ -z "$ipv4" ]; then
      ipv4=$(curl_base -f -4 https://ipv4.icanhazip.com 2>/dev/null | tr -d '[:space:]' || true)
      is_valid_ipv4 "$ipv4" || ipv4=""
    fi
    ipv6=$(curl_base -f -6 https://api6.ipify.org 2>/dev/null | tr -d '[:space:]' || true)
  fi
  is_valid_ipv6 "$ipv6" || ipv6=""

  if [ -z "$ipv4" ]; then
    fail "无法获取合法的出站 IPv4 地址（请检查网络或 --proxy 参数）。"
    return 1
  fi
  info "出站 IPv4   : ${ipv4}"

  local cn_nic_v6=""
  if have_cmd ip; then
    cn_nic_v6=$(ip -6 addr show scope global 2>/dev/null | awk '/inet6 (240e|2408|2409|240a|240c):/{sub(/\/.*/, "", $2); print $2}' | paste -sd ',' - || true)
  fi

  if [ -n "$ipv6" ] && [ "$ipv6" != "$ipv4" ]; then
    warn "出站 IPv6   : ${ipv6}（当前存在 IPv6 出口，如无需双栈请在客户端关闭 IPv6 防意外泄漏）"
  elif [ "$in_proxy_mode" -eq 1 ]; then
    local direct_v6=""
    direct_v6=$(HTTP_PROXY="" HTTPS_PROXY="" ALL_PROXY="" http_proxy="" https_proxy="" all_proxy="" NO_PROXY="*" no_proxy="*" curl -q -f -sS -6 --noproxy "*" --max-time 3 https://api6.ipify.org 2>/dev/null | tr -d '[:space:]' || true)
    is_valid_ipv6 "$direct_v6" || direct_v6=""
    if [ -n "$direct_v6" ]; then
      warn "出站 IPv6   : 代理节点本身无 IPv6，但本机存在可绕过系统代理直连的原生 IPv6 (${direct_v6})，未开全局 TUN 时建议关闭网卡 IPv6 防旁路泄漏"
    elif [ -n "$cn_nic_v6" ]; then
      warn "出站 IPv6   : 代理节点本身无 IPv6，但本机网卡分配了国内运营商公网 IPv6 (${cn_nic_v6})，未开全局 TUN 时建议关闭网卡 IPv6 防旁路泄漏"
    else
      ok "出站 IPv6   : 未启用 / 无 IPv6 泄漏"
    fi
  else
    if [ -n "$cn_nic_v6" ]; then
      warn "出站 IPv6   : 探针未连出 IPv6，但网卡存在国内公网 IPv6 (${cn_nic_v6})，建议确认已禁用 IPv6 路由"
    else
      ok "出站 IPv6   : 未启用 / 无 IPv6 泄漏"
    fi
  fi

  local ptr=""
  if have_cmd dig; then
    ptr=$( (dig +short -x "$ipv4" 2>/dev/null || true) | head -n 1 | sed 's/\.$//' )
  elif have_cmd host; then
    ptr=$( (host "$ipv4" 2>/dev/null || true) | awk '/domain name pointer/{print $5}' | head -n 1 | sed 's/\.$//' )
  elif have_cmd python3; then
    ptr=$(python3 -c 'import socket,sys; print(socket.gethostbyaddr(sys.argv[1])[0])' "$ipv4" 2>/dev/null || true)
    [ "$ptr" = "$ipv4" ] && ptr=""
  fi
  if [ -z "$ptr" ] && have_cmd python3; then
    local rev_ip=""
    rev_ip=$(printf "%s" "$ipv4" | awk -F. 'NF==4{print $4"."$3"."$2"."$1".in-addr.arpa"}')
    if [ -n "$rev_ip" ]; then
      ptr=$(curl_base -H "Accept: application/dns-json" "https://dns.google/resolve?name=${rev_ip}&type=PTR" 2>/dev/null | python3 -c "import sys,json; d=json.load(sys.stdin); ans=[a['data'].rstrip('.') for a in d.get('Answer',[]) if a.get('type')==12]; print(ans[0] if ans else '')" 2>/dev/null || true)
    fi
  fi
  [ "$ptr" = "$ipv4" ] && ptr=""
  info "PTR 反向解析: ${ptr:-无 PTR 记录}"

  echo ""
  printf -- "  ${WHITE}[2/4] 海外原生数据库交叉查询 (ipinfo + IP2Location + RDAP + ip-api + ipapi.is)${R}\n"
  hr

  local ipinfo_json="" ip2loc_json="" rdap_json="" ipapi_json="" ipapicom_json="" clean_ipapi_key=""
  ipinfo_json=$(curl_base -H "Accept: application/json" "https://ipinfo.io/${ipv4}/json" 2>/dev/null || true)
  ip2loc_json=$(curl_base -H "Accept: application/json" "https://api.ip2location.io/?ip=${ipv4}" 2>/dev/null || true)
  rdap_json=$(curl_base -L -H "Accept: application/rdap+json, application/json" "https://rdap.org/ip/${ipv4}" 2>/dev/null || true)
  ipapicom_json=$(curl_base "http://ip-api.com/json/${ipv4}?fields=status,country,countryCode,regionName,city,isp,org,as,hosting,proxy,mobile,query" 2>/dev/null || true)
  if [ -n "${IPAPI_IS_KEY:-}" ]; then
    clean_ipapi_key=$(printf '%s' "$IPAPI_IS_KEY" | tr -d '[:space:]\r\n')
  fi
  if [ -n "$clean_ipapi_key" ]; then
    local enc_ipapi_key
    enc_ipapi_key=$(urlencode_str "$clean_ipapi_key")
    # 统一通过 curl_base --cfg-url 走 curl -K - 传入，代理账密与 API Key 均不出现在进程参数中
    ipapi_json=$(curl_base --cfg-url "https://api.ipapi.is/?q=${ipv4}&key=${enc_ipapi_key}" 2>/dev/null || true)
  else
    ipapi_json=$(curl_base "https://api.ipapi.is/?q=${ipv4}" 2>/dev/null || true)
  fi

  if have_cmd python3; then
    python3 - "$ipv4" "$ipinfo_json" "$ip2loc_json" "$rdap_json" "$ipapicom_json" "$ipapi_json" <<'PY'
import sys, json, os

ip, raw_info, raw_ip2loc, raw_rdap, raw_ipapicom, raw_ipapi = sys.argv[1:7]

try:
    d = json.loads(raw_info) if raw_info else {}
    if isinstance(d, dict) and d.get("ip"):
        print(f"  [信息] ipinfo.io     : {d.get('country','?')}, {d.get('region','?')}, {d.get('city','?')} | {d.get('org','?')} | 时区={d.get('timezone','?')}")
        if d.get("anycast"):
            print("  [信息] ipinfo.io     : Anycast=true（任播地址）")
    else:
        print("  [信息] ipinfo.io     : 暂不可用或触发限流")
except Exception:
    print("  [信息] ipinfo.io     : 暂不可用或触发限流")

try:
    l = json.loads(raw_ip2loc) if raw_ip2loc else {}
    if isinstance(l, dict) and l.get("ip"):
        pnote = "已标为代理" if l.get("is_proxy") else "未被标为代理"
        print(f"  [信息] IP2Location   : {l.get('country_code','?')}, {l.get('region_name','?')}, {l.get('city_name','?')} | AS{l.get('asn','?')} ({l.get('as','?')}) | is_proxy={str(l.get('is_proxy', False)).lower()}（{pnote}）")
except Exception:
    print("  [信息] IP2Location   : 暂不可用或触发限流")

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
        rtype = str(r.get("type", "?"))
        tnote = "运营商大网直分段" if "ALLOCATION" in rtype else ("细分子网/转租分配给下级机构" if "ASSIGNMENT" in rtype else rtype)
        print(f"  [信息] RIR 官方 RDAP : {r.get('handle','?')} ({r.get('name','?')}) | {rtype}（{tnote}） | 注册商={reg_str}" + (f" | 网段={cidrs}" if cidrs else ""))
except Exception:
    print("  [信息] RIR 官方 RDAP : 暂不可用或触发限流")

try:
    c = json.loads(raw_ipapicom) if raw_ipapicom else {}
    if isinstance(c, dict) and c.get("status") == "success":
        h = bool(c.get("hosting"))
        p = bool(c.get("proxy"))
        m = bool(c.get("mobile"))
        print(f"  [信息] ip-api.com    : {c.get('countryCode','?')}, {c.get('regionName','?')}, {c.get('city','?')} | ISP={c.get('isp','?')} | {c.get('as','?')}")
        print(f"  [信息] ip-api 标记   : hosting={str(h).lower()}（{'机房/托管标签' if h else '非机房段'}）, proxy={str(p).lower()}（{'代理标签' if p else '非公开代理'}）, mobile={str(m).lower()}（{'移动蜂窝' if m else '非蜂窝'}）")
except Exception:
    print("  [信息] ip-api.com    : 暂不可用或触发限流")

try:
    a = json.loads(raw_ipapi) if raw_ipapi else {}
    has_key = bool(os.environ.get("IPAPI_IS_KEY"))
    if isinstance(a, dict) and a.get("error"):
        print(f"  [信息] ipapi.is      : 查询失败 ({a.get('error')})")
    elif isinstance(a, dict) and a.get("ip") == ip:
        asn = a.get("asn")
        comp = a.get("company")
        asn_str = f"AS{asn.get('asn','?')} ({asn.get('org','?')}, type={asn.get('type','?')})" if isinstance(asn, dict) else str(asn or "?")
        comp_str = f"{comp.get('name','?')} (type={comp.get('type','?')})" if isinstance(comp, dict) else str(comp or "?")
        if any(k in a for k in ("is_datacenter", "is_proxy", "is_vpn", "is_abuser")):
            risk_str = f" | dc={a.get('is_datacenter','?')} proxy={a.get('is_proxy','?')} vpn={a.get('is_vpn','?')} abuser={a.get('is_abuser','?')}"
        elif has_key:
            risk_str = " (已带 Key 但未返回风控字段，请核对 Key 权限/额度)"
        else:
            risk_str = " (匿名精简版；设置 IPAPI_IS_KEY 可查风控字段)"
        print(f"  [信息] ipapi.is      : {asn_str} | 所属公司={comp_str}{risk_str}")
    else:
        print("  [信息] ipapi.is      : 未查到有效数据或触发限流")
except Exception:
    print("  [信息] ipapi.is      : 暂不可用或触发限流")
PY
  else
    printf "  %s\n" "$ipinfo_json" | head -c 400; echo ""
  fi

  echo ""
  printf -- "  ${WHITE}[3/4] 海外平台可达性与地区定位探测${R}\n"
  hr

  local cf_trace="" cf_loc="" cf_colo="" cf_ip=""
  cf_trace=$(curl_base "https://www.cloudflare.com/cdn-cgi/trace" 2>/dev/null || true)
  cf_loc=$(printf "%s\n" "$cf_trace" | awk -F= '/^loc=/{print $2}')
  cf_colo=$(printf "%s\n" "$cf_trace" | awk -F= '/^colo=/{print $2}')
  cf_ip=$(printf "%s\n" "$cf_trace" | awk -F= '/^ip=/{print $2}')
  if [ -n "$cf_loc" ]; then
    info "Cloudflare    : 地区=${cf_loc} | 节点=${cf_colo} | 出口IP=${cf_ip}"
    if [ "$cf_loc" = "CN" ] || [ "$cf_loc" = "HK" ] || [ "$cf_loc" = "RU" ]; then
      fail "Cloudflare 识别为受限地区: ${cf_loc}"
    else
      ok "Cloudflare 识别地区正常 (${cf_loc})"
    fi
  else
    warn "Cloudflare Trace 暂时无法连通。"
  fi

  probe_endpoint() {
    local label="$1" url="$2" allow_curl_cf="${3:-0}"
    local hdr_file body_file code cf_mit rc=0
    hdr_file=$(mktemp)
    body_file=$(mktemp)
    code=$(curl_base -D "$hdr_file" -o "$body_file" -w "%{http_code}" "$url" 2>/dev/null) || rc=$?
    if [ "$rc" -ne 0 ] || [ -z "$code" ] || [ "$code" = "000" ]; then
      code="000"
    fi
    cf_mit=$(grep -i '^cf-mitigated:' "$hdr_file" 2>/dev/null | tr -d '\r' | awk '{print $2}' || true)
    if [ "$code" = "000" ]; then
      fail "${label}: 连接超时或失败"
    elif [ "$code" = "451" ] || grep -qiE "App unavailable|unsupported_country|not available in your country" "$body_file" 2>/dev/null; then
      fail "${label}: HTTP ${code} - 当前地区受限"
    elif [ -n "$cf_mit" ] || grep -qi "Just a moment..." "$body_file" 2>/dev/null; then
      if [ "$allow_curl_cf" = "1" ]; then
        info "${label}: 可达 (HTTP ${code}, 非浏览器 curl 请求触发 CF JS 验证属正常现象)"
      else
        warn "${label}: HTTP ${code} - 触发 Cloudflare 托管质询"
      fi
    elif [ "$code" = "429" ]; then
      warn "${label}: HTTP 429 (请求受限 / 高复用共享出口)"
    elif [ "$code" -ge 500 ] 2>/dev/null; then
      fail "${label}: HTTP ${code} (目标服务或出口返回 5xx 错误)"
    elif [ "$code" = "403" ] && [ "$allow_curl_cf" != "1" ]; then
      warn "${label}: HTTP 403 (被拦截或拒绝访问)"
    else
      ok "${label}: 可达 (HTTP ${code}, 无地区限制)"
    fi
    rm -f "$hdr_file" "$body_file"
  }

  probe_endpoint "Claude 网页  " "https://claude.ai/login" 1
  probe_endpoint "Claude API   " "https://api.anthropic.com/" 0
  probe_endpoint "OpenAI 网页  " "https://chatgpt.com/" 1
  probe_endpoint "Meta / FB    " "https://www.facebook.com/" 0

  local g_code="" g_loc="" g_hdr g_rc=0
  g_hdr=$(mktemp)
  g_code=$(curl_base -D "$g_hdr" -o /dev/null -w "%{http_code}" "https://www.google.com/search?q=test" 2>/dev/null) || g_rc=$?
  if [ "$g_rc" -ne 0 ] || [ -z "$g_code" ] || [ "$g_code" = "000" ]; then
    g_code="000"
  fi
  g_loc=$(grep -i '^location:' "$g_hdr" 2>/dev/null | head -n 1 | tr -d '\r' || true)
  rm -f "$g_hdr"
  if [ "$g_code" = "429" ] || printf "%s" "$g_loc" | grep -qi "sorry/index"; then
    warn "Google 搜索   : 触发验证码 / 429"
  elif printf "%s" "$g_loc" | grep -qiE 'google\.cn|google\.com\.hk'; then
    fail "Google 搜索   : 被重定向至 CN/HK (${g_loc}) - IP 定位疑似漂移"
  elif [ "$g_code" = "200" ] || [ "$g_code" = "302" ]; then
    ok "Google 搜索   : HTTP ${g_code} (无验证码、无定位漂移)"
  else
    warn "Google 搜索   : HTTP ${g_code}"
  fi

  echo ""
  printf -- "  ${YELLOW}[4/4] 综合结论与使用提醒${R}\n"
  hr
  ok "以上为本出口在海外原生数据库（ipinfo / IP2Location / RIR RDAP / ip-api / ipapi.is）的客观归属与实际连通结果。"
  info "判断口诀: 无 proxy 标记且海外平台无 451/质询即可用；若 RIR 显示 DIRECT ALLOCATION + 带住宅 PTR 则原生家宽成色更好。"
  info "客户端请配合 TUN + 远程/FakeDNS + 禁用 IPv6 + WebRTC 防漏策略（仅靠 IP 本身不能保证 100% 不触风控）。"
}

# ==============================================================================
# 模块 2：中转 VPS 配置漏流审计 (3x-ui / Xray / sing-box)
# ==============================================================================
run_relay_audit() {
  echo ""
  printf -- "  ${WHITE}中转 VPS 服务端漏流安全审计 (3x-ui / Xray / sing-box)${R}\n"
  hr

  if have_cmd nft && nft list tables 2>/dev/null | grep -qE 'smtp_guard|att_guard'; then
    ok "主机防火墙: 已检测到 nftables 出站 TCP 25 防封表。"
  else
    warn "主机防火墙: 未检测到 nftables smtp_guard 表（建议封禁出站 TCP 25 防发信拖黑）。"
  fi

  local xray_cfg=""
  for p in /usr/local/x-ui/bin/config.json /etc/xray/config.json /usr/local/etc/xray/config.json; do
    if [ -f "$p" ]; then
      xray_cfg="$p"
      break
    fi
  done

  if [ -n "$xray_cfg" ]; then
    info "检测到 Xray 配置: ${xray_cfg}"
    if have_cmd python3; then
      python3 - "$xray_cfg" <<'PY'
import sys, json, os

path = sys.argv[1]
try:
    with open(path, encoding="utf-8") as f:
        cfg = json.load(f)
except (OSError, json.JSONDecodeError, UnicodeDecodeError) as e:
    print(f"  [异常] Xray 配置无法读取或 JSON 解析失败 ({path}): {e}")
    sys.exit(0)

inbounds = cfg.get("inbounds", [])
outbounds = cfg.get("outbounds", [])
routing = cfg.get("routing", {})
rules = routing.get("rules", [])
ds = routing.get("domainStrategy", "")

ob_tags = [o.get("tag") for o in outbounds]
blackhole_tags = {o.get("tag") for o in outbounds if o.get("protocol") == "blackhole"} | {"blocked", "block", "blackhole"}
non_base_obs = [
    o for o in outbounds
    if o.get("tag") not in ("direct", "api", "direct-loopback") and o.get("tag") not in blackhole_tags and o.get("protocol") not in ("freedom", "blackhole")
]
proxy_inbs = [i for i in inbounds if i.get("tag") != "api" and i.get("protocol") != "dokodemo-door"]

print(f"  [信息] 入站列表  : {[(i.get('tag'), i.get('port'), i.get('protocol')) for i in proxy_inbs]}")
print(f"  [信息] 出站列表  : {ob_tags}")

for i in proxy_inbs:
    sn = i.get("sniffing") or {}
    if not sn.get("enabled"):
        print(f"  [异常] 入站 '{i.get('tag')}' (端口 {i.get('port')}) 未开启 sniffing 流量嗅探（域名分流与 QUIC 识别将失效）。")
    else:
        print(f"  [通过] 入站 '{i.get('tag')}' sniffing 嗅探已开启。")

if ds == "IPOnDemand":
    print("  [通过] routing.domainStrategy 为 IPOnDemand（正常）。")
elif ds == "IPIfNonMatch":
    print("  [异常] routing.domainStrategy 为 IPIfNonMatch（中转机上会绕过 geoip:private/cn 拦截，请改为 IPOnDemand）。")
else:
    print(f"  [注意] routing.domainStrategy 为 '{ds or '未设置'}'（建议设为 IPOnDemand）。")

has_p25 = any(r.get("outboundTag") in blackhole_tags and "25" in str(r.get("port", "")).split(",") for r in rules)
print("  [通过] 路由层已封禁出站 TCP 25 (SMTP)。" if has_p25 else "  [注意] 路由层未封禁出站 25 端口。")

has_google_direct = any(
    r.get("outboundTag") == "direct" and any("geosite:google" in str(d) for d in (r.get("domain") or []))
    for r in rules
)
if has_google_direct:
    if non_base_obs:
        print("  [异常] 严重漏流: 中转机存在 'geosite:google -> direct'！会截胡 stun.l.google.com 导致 WebRTC 暴露中转机 IP！")
    else:
        print("  [注意] 存在 'geosite:google -> direct'。若后续手工添加落地出站，会截胡 STUN 泄漏中转 IP，建议收窄为 dl.google.com/gvt1.com/gvt2.com。")
else:
    print("  [通过] 未发现整包 'geosite:google -> direct' STUN 泄漏规则。")

if non_base_obs:
    routed_inbs = set()
    for r in rules:
        if r.get("outboundTag") in [o.get("tag") for o in non_base_obs]:
            for t in (r.get("inboundTag") or []):
                routed_inbs.add(t)
    for i in proxy_inbs:
        t = i.get("tag")
        if t not in routed_inbs:
            print(f"  [注意] 入站 '{t}' (端口 {i.get('port')}) 未绑定到任何落地出站，将回落默认 '{ob_tags[0] if ob_tags else '?'}' 直出（请确认是否故意分流）。")
        else:
            print(f"  [通过] 入站 '{t}' 已绑定落地出站。")
    has_udp443_block = any(
        r.get("outboundTag") in blackhole_tags and "udp" in str(r.get("network", "")).lower() and "443" in str(r.get("port", ""))
        for r in rules
    )
    print("  [通过] 中转路由已拦截 UDP 443 (QUIC)。" if has_udp443_block else "  [注意] 中转路由未拦截 UDP 443 (QUIC)，建议屏蔽以防浏览器/Meta 走 QUIC 绕过或断流。")
PY
    else
      warn "需要 python3 解析 Xray JSON 配置。"
    fi
  else
    info "本机未发现 Xray / 3x-ui 配置文件。"
  fi

  if [ -f /etc/sing-box/config.json ]; then
    info "检测到 sing-box 配置: /etc/sing-box/config.json"
    if have_cmd python3; then
      python3 - /etc/sing-box/config.json <<'PY'
import sys, json, os
try:
    with open(sys.argv[1], encoding="utf-8") as f:
        cfg = json.load(f)
except (OSError, json.JSONDecodeError, UnicodeDecodeError) as e:
    print(f"  [异常] sing-box 配置无法读取或 JSON 解析失败 ({sys.argv[1]}): {e}")
    sys.exit(0)
rules = (cfg.get("route") or {}).get("rules") or []
has_p25 = any(r.get("action") == "reject" and (25 in (r.get("port") or []) if isinstance(r.get("port"), list) else r.get("port") == 25) for r in rules)
print("  [通过] sing-box 已封禁 25 端口。" if has_p25 else "  [注意] sing-box 未封禁 25 端口。")
has_resolve = any(r.get("action") == "resolve" for r in rules)
print("  [通过] sing-box 已在 IP 规则前配置显式 resolve 动作。" if has_resolve else "  [注意] sing-box 缺少显式 resolve 动作。")
PY
    fi
  fi
}

# ==============================================================================
# 模块 3：Claude 遥测审计 (OTLP 4317/4318, Datadog) & 本地多路径缓存备份清理
# ==============================================================================
run_claude_clean() {
  echo ""
  printf -- "  ${WHITE}Claude 遥测审计 (OTLP 4317/4318 / Datadog) 与本地缓存净化${R}\n"
  hr

  local otlp_found=0
  for v in CLAUDE_CODE_ENABLE_TELEMETRY OTEL_EXPORTER_OTLP_ENDPOINT OTEL_EXPORTER_OTLP_METRICS_ENDPOINT OTEL_EXPORTER_OTLP_LOGS_ENDPOINT OTEL_METRICS_EXPORTER OTEL_LOGS_EXPORTER; do
    if [ -n "${!v:-}" ]; then
      warn "检测到 OTLP 环境变量: ${v}=${!v} (通常使用 TCP 4317/4318 向远端发送指标)"
      otlp_found=1
    fi
  done
  if [ "$otlp_found" -eq 0 ]; then
    ok "当前 Shell 未启用 OTLP 自定义遥测环境变量。"
  fi

  local _ss_out=""
  if have_cmd ss; then
    _ss_out=$(ss -tunap 2>/dev/null || true)
  fi
  if [ -n "$_ss_out" ] && grep -E ':(4317|4318)\b' >/dev/null 2>&1 <<<"$_ss_out"; then
    warn "检测到 TCP 4317/4318 端口存在活跃连接，建议检查是否为 OTLP 收集器。"
  else
    ok "未检测到 4317 / 4318 (OTLP) 端口活跃连接。"
  fi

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
        if not isinstance(data, dict):
            raise ValueError("settings.json 根节点不是 JSON 对象")
    except Exception as e:
        print(f"  [失败] 现有配置文件解析失败，已保留原文件未覆盖 ({path}): {e}")
        sys.exit(1)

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
    print(f"  [通过] 已按需写入 CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1 关闭非必要上报 -> {path}")
else:
    print(f"  [通过] Claude 非必要上报此前已配置关闭 -> {path}")
print("  [信息] 副作用提醒: 关闭非必要流量会同步停用 GrowthBook 远程灰度特性与自动更新；如需恢复默认，请直接删除该字段（勿设为 0）。")
PY
  else
    warn "未找到 python3，请手工在 ${settings_file} 添加 \"CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC\": \"1\"。"
  fi

  local claude_json="${HOME}/.claude.json"
  local ts
  ts=$(date +%Y%m%d_%H%M%S)
  if [ "$RESET_AUTH" -eq 1 ]; then
    if have_cmd pgrep && pgrep -f '[Cc]laude\.app|[Cc]laude-desktop' >/dev/null 2>&1; then
      warn "检测到 Claude Desktop 仍在运行！请先彻底退出 (Cmd+Q / Quit)，否则退出瞬间可能把旧状态写回磁盘。"
    fi
    local backup_dir
    backup_dir=$(mktemp -d "${HOME}/.claude_backup_${ts}_XXXXXX")
    if [ -f "$claude_json" ]; then
      cp -a "$claude_json" "${backup_dir}/dot_claude.json" || {
        fail "备份 ${claude_json} 失败，已中止清理以防丢失原文件"
        return 1
      }
      if have_cmd python3; then
        python3 - "$claude_json" <<'PY'
import sys, json, os
p = sys.argv[1]
try:
    with open(p, encoding="utf-8") as f:
        d = json.load(f)
    for k in ("oauthAccount", "userID", "anonymousId", "cachedStatsigGates", "cachedGrowthBookFeatures"):
        d.pop(k, None)
    with open(p, "w", encoding="utf-8") as f:
        json.dump(d, f, indent=2, ensure_ascii=False)
    print(f"  [通过] 已剥离旧账号/设备标识 -> {p}")
except Exception as e:
    print(f"  [注意] 清理 {p} 失败: {e}")
PY
      fi
    fi
    for cache_sub in "statsig" "todos" "shell-snapshots" "debug" ".credentials.json"; do
      if [ -e "${claude_dir}/${cache_sub}" ]; then
        mv "${claude_dir}/${cache_sub}" "${backup_dir}/" 2>/dev/null || true
      fi
    done
    for desk_dir in "${HOME}/Library/Application Support/Claude" "${HOME}/.config/Claude"; do
      if [ -d "$desk_dir" ]; then
        mv "$desk_dir" "${backup_dir}/Claude_Desktop_$(basename "$(dirname "$desk_dir")")" 2>/dev/null || true
        ok "已移出桌面端缓存: ${desk_dir} -> ${backup_dir}/"
      fi
    done
    for mac_item in "${HOME}/Library/Caches/com.anthropic.claudefordesktop"* "${HOME}/Library/Preferences/com.anthropic.claudefordesktop"*.plist; do
      if [ -e "$mac_item" ]; then
        mv "$mac_item" "${backup_dir}/" 2>/dev/null || true
        ok "已移出 macOS 缓存/配置: ${mac_item} -> ${backup_dir}/"
      fi
    done
    ok "旧环境完整备份路径: ${backup_dir}"
    info "浏览器提醒: 重新登录新号前，请手动清理浏览器中 claude.ai、anthropic.com、clau.de 的站点数据与 Cookie。"
  else
    if [ -f "$claude_json" ] || [ -d "${claude_dir}/statsig" ]; then
      info "检测到本地已有 Claude 登录/statsig 缓存。若因封号准备换新号，请加参数执行: --clean --reset-auth"
    else
      ok "未发现残留 Claude 登录或 statsig 缓存。"
    fi
  fi
}

# ==============================================================================
# 模块 4：生成多端防泄漏规则 (v2rayNG / Mihomo / Shadowrocket) & IP 漂移守卫
# ==============================================================================
run_generator() {
  mkdir -p "$GEN_OUT_DIR"
  echo ""
  printf -- "  %s正在生成多端防泄漏配置模板 -> %s%s\n" "${WHITE}" "${GEN_OUT_DIR}" "${R}"
  hr

  cat > "${GEN_OUT_DIR}/mihomo_antileak_rules.yaml" <<'EOF'
# 合入 Mihomo / Clash Meta 配置
# 请将 RESIDENTIAL_PROXY 替换为你的干净出口节点或策略组名称。

ipv6: false

dns:
  enable: true
  ipv6: false
  respect-rules: true
  enhanced-mode: fake-ip
  fake-ip-range: 198.18.0.1/16
  default-nameserver:
    - 223.5.5.5
    - 119.29.29.29
  proxy-server-nameserver:
    - https://dns.alidns.com/dns-query
    - https://doh.pub/dns-query
  direct-nameserver:
    - https://dns.alidns.com/dns-query
    - https://doh.pub/dns-query
  nameserver:
    - "https://1.1.1.1/dns-query#RESIDENTIAL_PROXY"
    - "https://8.8.8.8/dns-query#RESIDENTIAL_PROXY"
  nameserver-policy:
    "geosite:cn,private":
      - https://dns.alidns.com/dns-query
      - https://doh.pub/dns-query

rules:
  # 1. 屏蔽 UDP 443 (QUIC) 与 WebRTC STUN，防暴露真实 IP
  - AND,((NETWORK,UDP),(DST-PORT,443)),REJECT
  - DOMAIN-KEYWORD,stun.,REJECT
  - DOMAIN,stun1.l.google.com,REJECT
  - DOMAIN,stun2.l.google.com,REJECT
  - DOMAIN,stun3.l.google.com,REJECT
  - DOMAIN,stun4.l.google.com,REJECT

  # 2. AI 全家桶（Anthropic/OpenAI/Gemini/Grok/Perplexity/Cursor/Copilot 等 + 遥测域）
  - DOMAIN-SUFFIX,anthropic.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,anthropic.team,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,ant.dev,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,claude.ai,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,claude.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,clau.de,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,claude.site,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,claude.app,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,claude.dev,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,claude.new,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,claudeusercontent.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,claudemcpcontent.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,claudemcpclient.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,claudestudio.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,anthropic-com.ghost.io,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,anthropic.auth0.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,anthropic.com.cdn.cloudflare.net,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,chatbotclaude.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,claudeacademy.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,fpcdn.io,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,fpjs.io,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,fptls.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,intercom-messenger.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,intercom.io,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,intercomassets.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,intercomcdn.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,siftscience.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,statsigapi.net,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,usefathom.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,withpersona.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,yoti.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,claudepages.dev,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,servd-anthropic-website.b-cdn.net,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,datadoghq.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,statsig.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,sentry.io,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,oaistatsig.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,openai.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,openai.org,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,chatgpt.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,chatgpt.site,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,chat.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,sora.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,oaistatic.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,oaiusercontent.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,chatgpt.livekit.cloud,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,openai-api.arkoselabs.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,openai.com.cdn.cloudflare.net,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,openaiapi-site.azureedge.net,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,openaicom.imgix.net,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,openaiassets.blob.core.windows.net,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,openaicomproductionae4b.blob.core.windows.net,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,production-openaicom-storage.azureedge.net,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,openaicom-api-bdcpf8c6d2e9atf6.z01.azurefd.net,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,gemini.google.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,generativelanguage.googleapis.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,aistudio.google.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,makersuite.google.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,notebooklm.google.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,labs.google,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,deepmind.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,deepmind.google,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,antigravity.google,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,x.ai,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,grok.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,grokbot.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,grokipedia.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,perplexity.ai,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,perplexity.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,pplx.ai,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,cursor.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,cursor.sh,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,cursorapi.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,cursor-cdn.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,cursorvm.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,githubcopilot.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,copilot.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,copilot.microsoft.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,copilot.cloud.microsoft,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,copilot-proxy.githubusercontent.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,copilot-telemetry.githubusercontent.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,copilot-telemetry-service.githubusercontent.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,copilot-workspace.githubnext.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,windsurf.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,codeium.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,codeiumdata.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,kiro.dev,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,cline.bot,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,augmentcode.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,coderabbit.ai,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,coderabbit.gallery.vsassets.io,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,devin.ai,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,replit.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,v0.dev,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,v0.app,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,lovable.dev,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,bolt.new,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,zed.dev,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,opencode.ai,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,openclaw.ai,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,clawhub.ai,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,antspace.dev,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,manus.ai,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,manus.im,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,manus.space,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,manuscdn.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,genspark.ai,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,poe.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,poecdn.net,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,dify.ai,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,character.ai,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,lmarena.ai,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,arena.ai,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,huggingface.co,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,hf.co,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,hf.space,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,openrouter.ai,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,groq.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,mistral.ai,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,together.ai,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,together.xyz,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,fireworks.ai,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,deepinfra.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,replicate.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,replicate.delivery,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,cerebras.ai,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,chutes.ai,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,novita.ai,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,midjourney.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,runwayml.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,runway.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,suno.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,suno.ai,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,udio.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,elevenlabs.io,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,elevenlabs.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,elevenlabsusercontent.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,pika.art,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,lumalabs.ai,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,ideogram.ai,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,civitai.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,krea.ai,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,heygen.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,modelcontextprotocol.io,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,modelcontextprotocol.org,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,modelcontextprotocol.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,modelcontextprotocol.net,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,gateway.ai.cloudflare.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,ai.azure.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,challenges.cloudflare.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,hcaptcha.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,arkoselabs.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,recaptcha.net,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,stripe.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,stripe.network,RESIDENTIAL_PROXY
  - IP-CIDR,24.199.123.28/32,RESIDENTIAL_PROXY,no-resolve
  - IP-CIDR,64.23.132.171/32,RESIDENTIAL_PROXY,no-resolve
  - IP-CIDR,34.8.0.0/16,RESIDENTIAL_PROXY,no-resolve
  - IP-CIDR,160.79.104.0/21,RESIDENTIAL_PROXY,no-resolve
  - IP-CIDR,153.61.208.0/20,RESIDENTIAL_PROXY,no-resolve
  - IP-CIDR,153.61.224.0/22,RESIDENTIAL_PROXY,no-resolve

  # 3. Google / Telegram / X / Meta / TikTok 海外 / 流媒体
  - DOMAIN-SUFFIX,google.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,googleapis.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,gstatic.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,googleusercontent.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,googlevideo.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,youtube.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,ytimg.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,youtu.be,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,ggpht.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,gmail.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,gvt1.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,gvt2.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,google.dev,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,withgoogle.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,t.me,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,telegram.org,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,telegram.me,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,telegram.dog,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,telegra.ph,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,telesco.pe,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,tdesktop.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,tg.dev,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,tx.me,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,fragment.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,ton.org,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,toncenter.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,cdn-telegram.org,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,telegramdownload.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,graph.org,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,legra.ph,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,comments.app,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,contest.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,x.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,twitter.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,t.co,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,twimg.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,twimg.org,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,twimg.co,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,twttr.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,tweetdeck.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,meta.ai,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,meta.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,facebook.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,fb.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,fb.me,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,fbcdn.net,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,fbsbx.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,instagram.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,cdninstagram.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,threads.net,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,threads.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,whatsapp.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,whatsapp.net,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,wa.me,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,messenger.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,m.me,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,oculus.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,muse.ai,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,tiktok.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,tiktokv.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,tiktokv.us,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,tiktokv.eu,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,tiktokw.us,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,tiktokw.eu,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,tiktokcdn.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,tiktokcdn-us.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,tiktokcdn-eu.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,tiktokeu-cdn.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,tiktokrow-cdn.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,tiktokshop.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,tiktokglobalshopv.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,tiktokd.net,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,tiktokd.org,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,tik-tokapi.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,tiktokmusic.app,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,byteoversea.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,byteoversea.net,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,ibytedtos.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,ibyteimg.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,sgpstatp.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,sgsnssdk.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,muscdn.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,musical.ly,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,ttlivecdn.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,ttwstatic.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,ttwebview.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,capcut.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,capcutapi.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,capcutapi.us,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,capcutcdn-us.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,capcutstatic.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,bytegecko-i18n.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,byteintlapi.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,byteintl.net,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,larksuite.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,larksuitecdn.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,larksuiteimg.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,larkoffice.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,ciciai.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,ciciaicdn.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,coze.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,trae.ai,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,lemon8-app.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,marscode.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,netflix.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,netflix.net,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,nflxvideo.net,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,nflximg.net,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,nflximg.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,nflxext.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,nflxso.net,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,fast.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,disneyplus.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,disney-plus.net,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,dssott.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,bamgrid.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,disneystreaming.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,spotify.com,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,scdn.co,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,spoti.fi,RESIDENTIAL_PROXY
  - DOMAIN-SUFFIX,spotifycdn.com,RESIDENTIAL_PROXY
  - IP-CIDR,91.105.192.0/23,RESIDENTIAL_PROXY,no-resolve
  - IP-CIDR,91.108.4.0/22,RESIDENTIAL_PROXY,no-resolve
  - IP-CIDR,91.108.8.0/21,RESIDENTIAL_PROXY,no-resolve
  - IP-CIDR,91.108.16.0/21,RESIDENTIAL_PROXY,no-resolve
  - IP-CIDR,91.108.56.0/22,RESIDENTIAL_PROXY,no-resolve
  - IP-CIDR,95.161.64.0/20,RESIDENTIAL_PROXY,no-resolve
  - IP-CIDR,109.239.140.0/24,RESIDENTIAL_PROXY,no-resolve
  - IP-CIDR,149.154.160.0/20,RESIDENTIAL_PROXY,no-resolve
  - IP-CIDR,185.76.151.0/24,RESIDENTIAL_PROXY,no-resolve
  - IP-CIDR,5.28.192.0/18,RESIDENTIAL_PROXY,no-resolve
  - IP-CIDR,194.221.250.50/32,RESIDENTIAL_PROXY,no-resolve
  - IP-ASN,44907,RESIDENTIAL_PROXY,no-resolve
  - IP-ASN,59930,RESIDENTIAL_PROXY,no-resolve
  - IP-ASN,62014,RESIDENTIAL_PROXY,no-resolve
  - IP-ASN,62041,RESIDENTIAL_PROXY,no-resolve
  - IP-ASN,211157,RESIDENTIAL_PROXY,no-resolve
  - IP-ASN,32934,RESIDENTIAL_PROXY,no-resolve
EOF
  ok "已生成: ${GEN_OUT_DIR}/mihomo_antileak_rules.yaml"

  cat > "${GEN_OUT_DIR}/v2rayng_antileak_rules.json" <<'EOF'
[
  {
    "remarks": "屏蔽QUIC(UDP443)",
    "outboundTag": "block",
    "network": "udp",
    "port": "443",
    "enabled": true,
    "locked": false
  },
  {
    "remarks": "屏蔽WebRTC_STUN防漏真IP",
    "outboundTag": "block",
    "domain": [
      "keyword:stun.",
      "full:stun1.l.google.com",
      "full:stun2.l.google.com",
      "full:stun3.l.google.com",
      "full:stun4.l.google.com"
    ],
    "enabled": true,
    "locked": false
  },
  {
    "remarks": "私网与局域网直连",
    "outboundTag": "direct",
    "ip": [
      "geoip:private"
    ],
    "enabled": true,
    "locked": false
  },
  {
    "remarks": "局域网域名直连",
    "outboundTag": "direct",
    "domain": [
      "geosite:private"
    ],
    "enabled": true,
    "locked": false
  },
  {
    "remarks": "AI全家桶与遥测防分裂",
    "outboundTag": "proxy",
    "domain": [
      "domain:anthropic.com",
      "domain:anthropic.team",
      "domain:ant.dev",
      "domain:claude.ai",
      "domain:claude.com",
      "domain:clau.de",
      "domain:claude.site",
      "domain:claude.app",
      "domain:claude.dev",
      "domain:claude.new",
      "domain:claudeusercontent.com",
      "domain:claudemcpcontent.com",
      "domain:claudemcpclient.com",
      "domain:claudestudio.com",
      "domain:anthropic-com.ghost.io",
      "domain:anthropic.auth0.com",
      "domain:anthropic.com.cdn.cloudflare.net",
      "domain:chatbotclaude.com",
      "domain:claudeacademy.com",
      "domain:intercom-messenger.com",
      "domain:intercom.io",
      "domain:intercomassets.com",
      "domain:intercomcdn.com",
      "domain:siftscience.com",
      "domain:statsigapi.net",
      "domain:usefathom.com",
      "domain:withpersona.com",
      "domain:yoti.com",
      "domain:claudepages.dev",
      "domain:servd-anthropic-website.b-cdn.net",
      "domain:datadoghq.com",
      "domain:statsig.com",
      "domain:sentry.io",
      "domain:oaistatsig.com",
      "domain:openai.com",
      "domain:openai.org",
      "domain:chatgpt.com",
      "domain:chatgpt.site",
      "domain:chat.com",
      "domain:sora.com",
      "domain:oaistatic.com",
      "domain:oaiusercontent.com",
      "domain:chatgpt.livekit.cloud",
      "domain:openai-api.arkoselabs.com",
      "domain:openai.com.cdn.cloudflare.net",
      "domain:openaiapi-site.azureedge.net",
      "domain:openaicom.imgix.net",
      "domain:openaiassets.blob.core.windows.net",
      "domain:openaicomproductionae4b.blob.core.windows.net",
      "domain:production-openaicom-storage.azureedge.net",
      "domain:openaicom-api-bdcpf8c6d2e9atf6.z01.azurefd.net",
      "domain:gemini.google.com",
      "domain:generativelanguage.googleapis.com",
      "domain:aistudio.google.com",
      "domain:makersuite.google.com",
      "domain:notebooklm.google.com",
      "domain:labs.google",
      "domain:deepmind.com",
      "domain:deepmind.google",
      "domain:antigravity.google",
      "domain:x.ai",
      "domain:grok.com",
      "domain:grokbot.com",
      "domain:grokipedia.com",
      "domain:perplexity.ai",
      "domain:perplexity.com",
      "domain:pplx.ai",
      "domain:cursor.com",
      "domain:cursor.sh",
      "domain:cursorapi.com",
      "domain:cursor-cdn.com",
      "domain:cursorvm.com",
      "domain:githubcopilot.com",
      "domain:copilot.com",
      "domain:copilot.microsoft.com",
      "domain:copilot.cloud.microsoft",
      "domain:copilot-proxy.githubusercontent.com",
      "domain:copilot-telemetry.githubusercontent.com",
      "domain:copilot-telemetry-service.githubusercontent.com",
      "domain:copilot-workspace.githubnext.com",
      "domain:windsurf.com",
      "domain:codeium.com",
      "domain:codeiumdata.com",
      "domain:kiro.dev",
      "domain:cline.bot",
      "domain:augmentcode.com",
      "domain:coderabbit.ai",
      "domain:coderabbit.gallery.vsassets.io",
      "domain:devin.ai",
      "domain:replit.com",
      "domain:v0.dev",
      "domain:v0.app",
      "domain:lovable.dev",
      "domain:bolt.new",
      "domain:zed.dev",
      "domain:opencode.ai",
      "domain:openclaw.ai",
      "domain:clawhub.ai",
      "domain:antspace.dev",
      "domain:manus.ai",
      "domain:manus.im",
      "domain:manus.space",
      "domain:manuscdn.com",
      "domain:genspark.ai",
      "domain:poe.com",
      "domain:poecdn.net",
      "domain:dify.ai",
      "domain:character.ai",
      "domain:lmarena.ai",
      "domain:arena.ai",
      "domain:huggingface.co",
      "domain:hf.co",
      "domain:hf.space",
      "domain:openrouter.ai",
      "domain:groq.com",
      "domain:mistral.ai",
      "domain:together.ai",
      "domain:together.xyz",
      "domain:fireworks.ai",
      "domain:deepinfra.com",
      "domain:replicate.com",
      "domain:replicate.delivery",
      "domain:cerebras.ai",
      "domain:chutes.ai",
      "domain:novita.ai",
      "domain:midjourney.com",
      "domain:runwayml.com",
      "domain:runway.com",
      "domain:suno.com",
      "domain:suno.ai",
      "domain:udio.com",
      "domain:elevenlabs.io",
      "domain:elevenlabs.com",
      "domain:elevenlabsusercontent.com",
      "domain:pika.art",
      "domain:lumalabs.ai",
      "domain:ideogram.ai",
      "domain:civitai.com",
      "domain:krea.ai",
      "domain:heygen.com",
      "domain:modelcontextprotocol.io",
      "domain:modelcontextprotocol.org",
      "domain:modelcontextprotocol.com",
      "domain:modelcontextprotocol.net",
      "domain:gateway.ai.cloudflare.com",
      "domain:ai.azure.com",
      "domain:challenges.cloudflare.com",
      "domain:hcaptcha.com",
      "domain:arkoselabs.com",
      "domain:recaptcha.net",
      "domain:stripe.com",
      "domain:stripe.network",
      "geosite:openai",
      "geosite:anthropic",
      "domain:fpcdn.io",
      "domain:fptls.com",
      "domain:fpjs.io"
    ],
    "enabled": true,
    "locked": false
  },
  {
    "remarks": "AI直连节点IP",
    "outboundTag": "proxy",
    "ip": [
      "24.199.123.28/32",
      "64.23.132.171/32",
      "34.8.0.0/16",
      "160.79.104.0/21",
      "153.61.208.0/20",
      "153.61.224.0/22"
    ],
    "enabled": true,
    "locked": false
  },
  {
    "remarks": "Google_X_Meta_TG_TikTok_流媒体",
    "outboundTag": "proxy",
    "domain": [
      "domain:google.com",
      "domain:googleapis.com",
      "domain:gstatic.com",
      "domain:googleusercontent.com",
      "domain:googlevideo.com",
      "domain:youtube.com",
      "domain:ytimg.com",
      "domain:youtu.be",
      "domain:ggpht.com",
      "domain:gmail.com",
      "domain:gvt1.com",
      "domain:gvt2.com",
      "domain:google.dev",
      "domain:withgoogle.com",
      "domain:t.me",
      "domain:telegram.org",
      "domain:telegram.me",
      "domain:telegram.dog",
      "domain:telegra.ph",
      "domain:telesco.pe",
      "domain:tdesktop.com",
      "domain:tg.dev",
      "domain:tx.me",
      "domain:fragment.com",
      "domain:ton.org",
      "domain:toncenter.com",
      "domain:cdn-telegram.org",
      "domain:telegramdownload.com",
      "domain:graph.org",
      "domain:legra.ph",
      "domain:comments.app",
      "domain:contest.com",
      "domain:x.com",
      "domain:twitter.com",
      "domain:t.co",
      "domain:twimg.com",
      "domain:twimg.org",
      "domain:twimg.co",
      "domain:twttr.com",
      "domain:tweetdeck.com",
      "domain:meta.ai",
      "domain:meta.com",
      "domain:facebook.com",
      "domain:fb.com",
      "domain:fb.me",
      "domain:fbcdn.net",
      "domain:fbsbx.com",
      "domain:instagram.com",
      "domain:cdninstagram.com",
      "domain:threads.net",
      "domain:threads.com",
      "domain:whatsapp.com",
      "domain:whatsapp.net",
      "domain:wa.me",
      "domain:messenger.com",
      "domain:m.me",
      "domain:oculus.com",
      "domain:muse.ai",
      "domain:tiktok.com",
      "domain:tiktokv.com",
      "domain:tiktokv.us",
      "domain:tiktokv.eu",
      "domain:tiktokw.us",
      "domain:tiktokw.eu",
      "domain:tiktokcdn.com",
      "domain:tiktokcdn-us.com",
      "domain:tiktokcdn-eu.com",
      "domain:tiktokeu-cdn.com",
      "domain:tiktokrow-cdn.com",
      "domain:tiktokshop.com",
      "domain:tiktokglobalshopv.com",
      "domain:tiktokd.net",
      "domain:tiktokd.org",
      "domain:tik-tokapi.com",
      "domain:tiktokmusic.app",
      "domain:byteoversea.com",
      "domain:byteoversea.net",
      "domain:ibytedtos.com",
      "domain:ibyteimg.com",
      "domain:sgpstatp.com",
      "domain:sgsnssdk.com",
      "domain:muscdn.com",
      "domain:musical.ly",
      "domain:ttlivecdn.com",
      "domain:ttwstatic.com",
      "domain:ttwebview.com",
      "domain:capcut.com",
      "domain:capcutapi.com",
      "domain:capcutapi.us",
      "domain:capcutcdn-us.com",
      "domain:capcutstatic.com",
      "domain:bytegecko-i18n.com",
      "domain:byteintlapi.com",
      "domain:byteintl.net",
      "domain:larksuite.com",
      "domain:larksuitecdn.com",
      "domain:larksuiteimg.com",
      "domain:larkoffice.com",
      "domain:ciciai.com",
      "domain:ciciaicdn.com",
      "domain:coze.com",
      "domain:trae.ai",
      "domain:lemon8-app.com",
      "domain:marscode.com",
      "domain:netflix.com",
      "domain:netflix.net",
      "domain:nflxvideo.net",
      "domain:nflximg.net",
      "domain:nflximg.com",
      "domain:nflxext.com",
      "domain:nflxso.net",
      "domain:fast.com",
      "domain:disneyplus.com",
      "domain:disney-plus.net",
      "domain:dssott.com",
      "domain:bamgrid.com",
      "domain:disneystreaming.com",
      "domain:spotify.com",
      "domain:scdn.co",
      "domain:spoti.fi",
      "domain:spotifycdn.com",
      "geosite:google",
      "geosite:telegram",
      "geosite:twitter",
      "geosite:meta",
      "geosite:tiktok",
      "geosite:netflix"
    ],
    "enabled": true,
    "locked": false
  },
  {
    "remarks": "Telegram官方IP段",
    "outboundTag": "proxy",
    "ip": [
      "91.105.192.0/23",
      "91.108.4.0/22",
      "91.108.8.0/21",
      "91.108.16.0/21",
      "91.108.56.0/22",
      "95.161.64.0/20",
      "109.239.140.0/24",
      "149.154.160.0/20",
      "185.76.151.0/24",
      "5.28.192.0/18",
      "194.221.250.50/32"
    ],
    "enabled": true,
    "locked": false
  },
  {
    "remarks": "国内公共DNS_IP直连",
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
    "remarks": "国内公共DNS域名直连",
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
    "remarks": "国内域名直连",
    "outboundTag": "direct",
    "domain": [
      "geosite:cn"
    ],
    "enabled": true,
    "locked": false
  },
  {
    "remarks": "国内IP直连",
    "outboundTag": "direct",
    "ip": [
      "geoip:cn"
    ],
    "enabled": true,
    "locked": false
  },
  {
    "remarks": "其余海外流量兜底",
    "outboundTag": "proxy",
    "port": "0-65535",
    "enabled": true,
    "locked": false
  }
]
EOF
  ok "已生成: ${GEN_OUT_DIR}/v2rayng_antileak_rules.json"

  cat > "${GEN_OUT_DIR}/shadowrocket_antileak.conf" <<'EOF'
# Shadowrocket AI & 跨境防漏分流配置 (CatEacc/vps-ip-check)
# 可直接作为完整配置导入小火箭，或复制 [Rule] 段合入现有配置

[General]
bypass-system = true
skip-proxy = 192.168.0.0/16, 10.0.0.0/8, 172.16.0.0/12, 100.64.0.0/10, localhost, *.local, *.lan, captive.apple.com, time.apple.com, *.ntp.org
tun-excluded-routes = 10.0.0.0/8, 100.64.0.0/10, 127.0.0.0/8, 169.254.0.0/16, 172.16.0.0/12, 192.0.0.0/24, 192.168.0.0/16
# 海外与未知域名 DoH 强制带 #proxy 走代理隧道，杜绝本地直连漏 DNS
dns-server = https://1.1.1.1/dns-query#proxy, https://8.8.8.8/dns-query#proxy
fallback-dns-server = https://1.1.1.1/dns-query#proxy, https://1.0.0.1/dns-query#proxy
direct-dns-server = https://223.5.5.5/dns-query, https://119.29.29.29/dns-query
proxy-dns-server = https://223.5.5.5/dns-query, https://119.29.29.29/dns-query
hijack-dns = *:53
ipv6 = false
prefer-ipv6 = false
dns-direct-system = false
dns-direct-fallback-proxy = false
icmp-auto-reply = true
always-reject-url-rewrite = false
private-ip-answer = true

[Rule]

# 1. 拦截 QUIC (UDP 443) 与 WebRTC STUN，防暴露真实 IP
AND,((PROTOCOL,UDP),(DEST-PORT,443)),REJECT
DOMAIN-KEYWORD,stun.,REJECT
DOMAIN,stun1.l.google.com,REJECT
DOMAIN,stun2.l.google.com,REJECT
DOMAIN,stun3.l.google.com,REJECT
DOMAIN,stun4.l.google.com,REJECT

# 2. 局域网与私网直连
DOMAIN-SUFFIX,local,DIRECT
DOMAIN-SUFFIX,lan,DIRECT
DOMAIN-SUFFIX,home.arpa,DIRECT
IP-CIDR,127.0.0.0/8,DIRECT,no-resolve
IP-CIDR,10.0.0.0/8,DIRECT,no-resolve
IP-CIDR,100.64.0.0/10,DIRECT,no-resolve
IP-CIDR,169.254.0.0/16,DIRECT,no-resolve
IP-CIDR,172.16.0.0/12,DIRECT,no-resolve
IP-CIDR,192.168.0.0/16,DIRECT,no-resolve

# 3. AI 全家桶（Anthropic/OpenAI/Gemini/Antigravity/Grok/Perplexity/Cursor/Copilot 等 + 遥测域）
DOMAIN-SUFFIX,anthropic.com,PROXY
DOMAIN-SUFFIX,anthropic.team,PROXY
DOMAIN-SUFFIX,ant.dev,PROXY
DOMAIN-SUFFIX,claude.ai,PROXY
DOMAIN-SUFFIX,claude.com,PROXY
DOMAIN-SUFFIX,clau.de,PROXY
DOMAIN-SUFFIX,claude.site,PROXY
DOMAIN-SUFFIX,claude.app,PROXY
DOMAIN-SUFFIX,claude.dev,PROXY
DOMAIN-SUFFIX,claude.new,PROXY
DOMAIN-SUFFIX,claudeusercontent.com,PROXY
DOMAIN-SUFFIX,claudemcpcontent.com,PROXY
DOMAIN-SUFFIX,claudemcpclient.com,PROXY
DOMAIN-SUFFIX,claudestudio.com,PROXY
DOMAIN-SUFFIX,anthropic-com.ghost.io,PROXY
DOMAIN-SUFFIX,anthropic.auth0.com,PROXY
DOMAIN-SUFFIX,anthropic.com.cdn.cloudflare.net,PROXY
DOMAIN-SUFFIX,chatbotclaude.com,PROXY
DOMAIN-SUFFIX,claudeacademy.com,PROXY
DOMAIN-SUFFIX,fpcdn.io,PROXY
DOMAIN-SUFFIX,fpjs.io,PROXY
DOMAIN-SUFFIX,fptls.com,PROXY
DOMAIN-SUFFIX,intercom-messenger.com,PROXY
DOMAIN-SUFFIX,intercom.io,PROXY
DOMAIN-SUFFIX,intercomassets.com,PROXY
DOMAIN-SUFFIX,intercomcdn.com,PROXY
DOMAIN-SUFFIX,siftscience.com,PROXY
DOMAIN-SUFFIX,statsigapi.net,PROXY
DOMAIN-SUFFIX,usefathom.com,PROXY
DOMAIN-SUFFIX,withpersona.com,PROXY
DOMAIN-SUFFIX,yoti.com,PROXY
DOMAIN-SUFFIX,claudepages.dev,PROXY
DOMAIN-SUFFIX,servd-anthropic-website.b-cdn.net,PROXY
DOMAIN-SUFFIX,datadoghq.com,PROXY
DOMAIN-SUFFIX,statsig.com,PROXY
DOMAIN-SUFFIX,sentry.io,PROXY
DOMAIN-SUFFIX,oaistatsig.com,PROXY
DOMAIN-SUFFIX,openai.com,PROXY
DOMAIN-SUFFIX,openai.org,PROXY
DOMAIN-SUFFIX,chatgpt.com,PROXY
DOMAIN-SUFFIX,chatgpt.site,PROXY
DOMAIN-SUFFIX,chat.com,PROXY
DOMAIN-SUFFIX,sora.com,PROXY
DOMAIN-SUFFIX,oaistatic.com,PROXY
DOMAIN-SUFFIX,oaiusercontent.com,PROXY
DOMAIN-SUFFIX,chatgpt.livekit.cloud,PROXY
DOMAIN-SUFFIX,openai-api.arkoselabs.com,PROXY
DOMAIN-SUFFIX,openai.com.cdn.cloudflare.net,PROXY
DOMAIN-SUFFIX,openaiapi-site.azureedge.net,PROXY
DOMAIN-SUFFIX,openaicom.imgix.net,PROXY
DOMAIN-SUFFIX,openaiassets.blob.core.windows.net,PROXY
DOMAIN-SUFFIX,openaicomproductionae4b.blob.core.windows.net,PROXY
DOMAIN-SUFFIX,production-openaicom-storage.azureedge.net,PROXY
DOMAIN-SUFFIX,openaicom-api-bdcpf8c6d2e9atf6.z01.azurefd.net,PROXY
DOMAIN-SUFFIX,gemini.google.com,PROXY
DOMAIN-SUFFIX,generativelanguage.googleapis.com,PROXY
DOMAIN-SUFFIX,aistudio.google.com,PROXY
DOMAIN-SUFFIX,makersuite.google.com,PROXY
DOMAIN-SUFFIX,notebooklm.google.com,PROXY
DOMAIN-SUFFIX,labs.google,PROXY
DOMAIN-SUFFIX,deepmind.com,PROXY
DOMAIN-SUFFIX,deepmind.google,PROXY
DOMAIN-SUFFIX,antigravity.google,PROXY
DOMAIN-SUFFIX,x.ai,PROXY
DOMAIN-SUFFIX,grok.com,PROXY
DOMAIN-SUFFIX,grokbot.com,PROXY
DOMAIN-SUFFIX,grokipedia.com,PROXY
DOMAIN-SUFFIX,perplexity.ai,PROXY
DOMAIN-SUFFIX,perplexity.com,PROXY
DOMAIN-SUFFIX,pplx.ai,PROXY
DOMAIN-SUFFIX,cursor.com,PROXY
DOMAIN-SUFFIX,cursor.sh,PROXY
DOMAIN-SUFFIX,cursorapi.com,PROXY
DOMAIN-SUFFIX,cursor-cdn.com,PROXY
DOMAIN-SUFFIX,cursorvm.com,PROXY
DOMAIN-SUFFIX,githubcopilot.com,PROXY
DOMAIN-SUFFIX,copilot.com,PROXY
DOMAIN-SUFFIX,copilot.microsoft.com,PROXY
DOMAIN-SUFFIX,copilot.cloud.microsoft,PROXY
DOMAIN-SUFFIX,copilot-proxy.githubusercontent.com,PROXY
DOMAIN-SUFFIX,copilot-telemetry.githubusercontent.com,PROXY
DOMAIN-SUFFIX,copilot-telemetry-service.githubusercontent.com,PROXY
DOMAIN-SUFFIX,copilot-workspace.githubnext.com,PROXY
DOMAIN-SUFFIX,windsurf.com,PROXY
DOMAIN-SUFFIX,codeium.com,PROXY
DOMAIN-SUFFIX,codeiumdata.com,PROXY
DOMAIN-SUFFIX,kiro.dev,PROXY
DOMAIN-SUFFIX,cline.bot,PROXY
DOMAIN-SUFFIX,augmentcode.com,PROXY
DOMAIN-SUFFIX,coderabbit.ai,PROXY
DOMAIN-SUFFIX,coderabbit.gallery.vsassets.io,PROXY
DOMAIN-SUFFIX,devin.ai,PROXY
DOMAIN-SUFFIX,replit.com,PROXY
DOMAIN-SUFFIX,v0.dev,PROXY
DOMAIN-SUFFIX,v0.app,PROXY
DOMAIN-SUFFIX,lovable.dev,PROXY
DOMAIN-SUFFIX,bolt.new,PROXY
DOMAIN-SUFFIX,zed.dev,PROXY
DOMAIN-SUFFIX,opencode.ai,PROXY
DOMAIN-SUFFIX,openclaw.ai,PROXY
DOMAIN-SUFFIX,clawhub.ai,PROXY
DOMAIN-SUFFIX,antspace.dev,PROXY
DOMAIN-SUFFIX,manus.ai,PROXY
DOMAIN-SUFFIX,manus.im,PROXY
DOMAIN-SUFFIX,manus.space,PROXY
DOMAIN-SUFFIX,manuscdn.com,PROXY
DOMAIN-SUFFIX,genspark.ai,PROXY
DOMAIN-SUFFIX,poe.com,PROXY
DOMAIN-SUFFIX,poecdn.net,PROXY
DOMAIN-SUFFIX,dify.ai,PROXY
DOMAIN-SUFFIX,character.ai,PROXY
DOMAIN-SUFFIX,lmarena.ai,PROXY
DOMAIN-SUFFIX,arena.ai,PROXY
DOMAIN-SUFFIX,huggingface.co,PROXY
DOMAIN-SUFFIX,hf.co,PROXY
DOMAIN-SUFFIX,hf.space,PROXY
DOMAIN-SUFFIX,openrouter.ai,PROXY
DOMAIN-SUFFIX,groq.com,PROXY
DOMAIN-SUFFIX,mistral.ai,PROXY
DOMAIN-SUFFIX,together.ai,PROXY
DOMAIN-SUFFIX,together.xyz,PROXY
DOMAIN-SUFFIX,fireworks.ai,PROXY
DOMAIN-SUFFIX,deepinfra.com,PROXY
DOMAIN-SUFFIX,replicate.com,PROXY
DOMAIN-SUFFIX,replicate.delivery,PROXY
DOMAIN-SUFFIX,cerebras.ai,PROXY
DOMAIN-SUFFIX,chutes.ai,PROXY
DOMAIN-SUFFIX,novita.ai,PROXY
DOMAIN-SUFFIX,midjourney.com,PROXY
DOMAIN-SUFFIX,runwayml.com,PROXY
DOMAIN-SUFFIX,runway.com,PROXY
DOMAIN-SUFFIX,suno.com,PROXY
DOMAIN-SUFFIX,suno.ai,PROXY
DOMAIN-SUFFIX,udio.com,PROXY
DOMAIN-SUFFIX,elevenlabs.io,PROXY
DOMAIN-SUFFIX,elevenlabs.com,PROXY
DOMAIN-SUFFIX,elevenlabsusercontent.com,PROXY
DOMAIN-SUFFIX,pika.art,PROXY
DOMAIN-SUFFIX,lumalabs.ai,PROXY
DOMAIN-SUFFIX,ideogram.ai,PROXY
DOMAIN-SUFFIX,civitai.com,PROXY
DOMAIN-SUFFIX,krea.ai,PROXY
DOMAIN-SUFFIX,heygen.com,PROXY
DOMAIN-SUFFIX,modelcontextprotocol.io,PROXY
DOMAIN-SUFFIX,modelcontextprotocol.org,PROXY
DOMAIN-SUFFIX,modelcontextprotocol.com,PROXY
DOMAIN-SUFFIX,modelcontextprotocol.net,PROXY
DOMAIN-SUFFIX,gateway.ai.cloudflare.com,PROXY
DOMAIN-SUFFIX,ai.azure.com,PROXY
DOMAIN-SUFFIX,challenges.cloudflare.com,PROXY
DOMAIN-SUFFIX,hcaptcha.com,PROXY
DOMAIN-SUFFIX,arkoselabs.com,PROXY
DOMAIN-SUFFIX,recaptcha.net,PROXY
DOMAIN-SUFFIX,stripe.com,PROXY
DOMAIN-SUFFIX,stripe.network,PROXY
IP-CIDR,24.199.123.28/32,PROXY,no-resolve
IP-CIDR,64.23.132.171/32,PROXY,no-resolve
IP-CIDR,34.8.0.0/16,PROXY,no-resolve
IP-CIDR,160.79.104.0/21,PROXY,no-resolve
IP-CIDR,153.61.208.0/20,PROXY,no-resolve
IP-CIDR,153.61.224.0/22,PROXY,no-resolve

# 4. Google
DOMAIN-SUFFIX,google.com,PROXY
DOMAIN-SUFFIX,googleapis.com,PROXY
DOMAIN-SUFFIX,gstatic.com,PROXY
DOMAIN-SUFFIX,googleusercontent.com,PROXY
DOMAIN-SUFFIX,googlevideo.com,PROXY
DOMAIN-SUFFIX,youtube.com,PROXY
DOMAIN-SUFFIX,ytimg.com,PROXY
DOMAIN-SUFFIX,youtu.be,PROXY
DOMAIN-SUFFIX,ggpht.com,PROXY
DOMAIN-SUFFIX,gmail.com,PROXY
DOMAIN-SUFFIX,gvt1.com,PROXY
DOMAIN-SUFFIX,gvt2.com,PROXY
DOMAIN-SUFFIX,google.dev,PROXY
DOMAIN-SUFFIX,withgoogle.com,PROXY

# 5. Telegram (域名 + 官方 IP 段 + ASN)
DOMAIN-SUFFIX,t.me,PROXY
DOMAIN-SUFFIX,telegram.org,PROXY
DOMAIN-SUFFIX,telegram.me,PROXY
DOMAIN-SUFFIX,telegram.dog,PROXY
DOMAIN-SUFFIX,telegra.ph,PROXY
DOMAIN-SUFFIX,telesco.pe,PROXY
DOMAIN-SUFFIX,tdesktop.com,PROXY
DOMAIN-SUFFIX,tg.dev,PROXY
DOMAIN-SUFFIX,tx.me,PROXY
DOMAIN-SUFFIX,fragment.com,PROXY
DOMAIN-SUFFIX,ton.org,PROXY
DOMAIN-SUFFIX,toncenter.com,PROXY
DOMAIN-SUFFIX,cdn-telegram.org,PROXY
DOMAIN-SUFFIX,telegramdownload.com,PROXY
DOMAIN-SUFFIX,graph.org,PROXY
DOMAIN-SUFFIX,legra.ph,PROXY
DOMAIN-SUFFIX,comments.app,PROXY
DOMAIN-SUFFIX,contest.com,PROXY
IP-CIDR,91.105.192.0/23,PROXY,no-resolve
IP-CIDR,91.108.4.0/22,PROXY,no-resolve
IP-CIDR,91.108.8.0/21,PROXY,no-resolve
IP-CIDR,91.108.16.0/21,PROXY,no-resolve
IP-CIDR,91.108.56.0/22,PROXY,no-resolve
IP-CIDR,95.161.64.0/20,PROXY,no-resolve
IP-CIDR,109.239.140.0/24,PROXY,no-resolve
IP-CIDR,149.154.160.0/20,PROXY,no-resolve
IP-CIDR,185.76.151.0/24,PROXY,no-resolve
IP-CIDR,5.28.192.0/18,PROXY,no-resolve
IP-CIDR,194.221.250.50/32,PROXY,no-resolve
IP-ASN,44907,PROXY,no-resolve
IP-ASN,59930,PROXY,no-resolve
IP-ASN,62014,PROXY,no-resolve
IP-ASN,62041,PROXY,no-resolve
IP-ASN,211157,PROXY,no-resolve

# 6. X (Twitter)
DOMAIN-SUFFIX,x.com,PROXY
DOMAIN-SUFFIX,twitter.com,PROXY
DOMAIN-SUFFIX,t.co,PROXY
DOMAIN-SUFFIX,twimg.com,PROXY
DOMAIN-SUFFIX,twimg.org,PROXY
DOMAIN-SUFFIX,twimg.co,PROXY
DOMAIN-SUFFIX,twttr.com,PROXY
DOMAIN-SUFFIX,tweetdeck.com,PROXY

# 7. Meta (Facebook / Instagram / Threads / WhatsApp)
DOMAIN-SUFFIX,meta.ai,PROXY
DOMAIN-SUFFIX,meta.com,PROXY
DOMAIN-SUFFIX,facebook.com,PROXY
DOMAIN-SUFFIX,fb.com,PROXY
DOMAIN-SUFFIX,fb.me,PROXY
DOMAIN-SUFFIX,fbcdn.net,PROXY
DOMAIN-SUFFIX,fbsbx.com,PROXY
DOMAIN-SUFFIX,instagram.com,PROXY
DOMAIN-SUFFIX,cdninstagram.com,PROXY
DOMAIN-SUFFIX,threads.net,PROXY
DOMAIN-SUFFIX,threads.com,PROXY
DOMAIN-SUFFIX,whatsapp.com,PROXY
DOMAIN-SUFFIX,whatsapp.net,PROXY
DOMAIN-SUFFIX,wa.me,PROXY
DOMAIN-SUFFIX,messenger.com,PROXY
DOMAIN-SUFFIX,m.me,PROXY
DOMAIN-SUFFIX,oculus.com,PROXY
DOMAIN-SUFFIX,muse.ai,PROXY
IP-ASN,32934,PROXY,no-resolve

# 8. TikTok / CapCut / Lark 海外（字节海内外严格划开，不误伤抖音）
DOMAIN-SUFFIX,tiktok.com,PROXY
DOMAIN-SUFFIX,tiktokv.com,PROXY
DOMAIN-SUFFIX,tiktokv.us,PROXY
DOMAIN-SUFFIX,tiktokv.eu,PROXY
DOMAIN-SUFFIX,tiktokw.us,PROXY
DOMAIN-SUFFIX,tiktokw.eu,PROXY
DOMAIN-SUFFIX,tiktokcdn.com,PROXY
DOMAIN-SUFFIX,tiktokcdn-us.com,PROXY
DOMAIN-SUFFIX,tiktokcdn-eu.com,PROXY
DOMAIN-SUFFIX,tiktokeu-cdn.com,PROXY
DOMAIN-SUFFIX,tiktokrow-cdn.com,PROXY
DOMAIN-SUFFIX,tiktokshop.com,PROXY
DOMAIN-SUFFIX,tiktokglobalshopv.com,PROXY
DOMAIN-SUFFIX,tiktokd.net,PROXY
DOMAIN-SUFFIX,tiktokd.org,PROXY
DOMAIN-SUFFIX,tik-tokapi.com,PROXY
DOMAIN-SUFFIX,tiktokmusic.app,PROXY
DOMAIN-SUFFIX,byteoversea.com,PROXY
DOMAIN-SUFFIX,byteoversea.net,PROXY
DOMAIN-SUFFIX,ibytedtos.com,PROXY
DOMAIN-SUFFIX,ibyteimg.com,PROXY
DOMAIN-SUFFIX,sgpstatp.com,PROXY
DOMAIN-SUFFIX,sgsnssdk.com,PROXY
DOMAIN-SUFFIX,muscdn.com,PROXY
DOMAIN-SUFFIX,musical.ly,PROXY
DOMAIN-SUFFIX,ttlivecdn.com,PROXY
DOMAIN-SUFFIX,ttwstatic.com,PROXY
DOMAIN-SUFFIX,ttwebview.com,PROXY
DOMAIN-SUFFIX,capcut.com,PROXY
DOMAIN-SUFFIX,capcutapi.com,PROXY
DOMAIN-SUFFIX,capcutapi.us,PROXY
DOMAIN-SUFFIX,capcutcdn-us.com,PROXY
DOMAIN-SUFFIX,capcutstatic.com,PROXY
DOMAIN-SUFFIX,bytegecko-i18n.com,PROXY
DOMAIN-SUFFIX,byteintlapi.com,PROXY
DOMAIN-SUFFIX,byteintl.net,PROXY
DOMAIN-SUFFIX,larksuite.com,PROXY
DOMAIN-SUFFIX,larksuitecdn.com,PROXY
DOMAIN-SUFFIX,larksuiteimg.com,PROXY
DOMAIN-SUFFIX,larkoffice.com,PROXY
DOMAIN-SUFFIX,ciciai.com,PROXY
DOMAIN-SUFFIX,ciciaicdn.com,PROXY
DOMAIN-SUFFIX,coze.com,PROXY
DOMAIN-SUFFIX,trae.ai,PROXY
DOMAIN-SUFFIX,lemon8-app.com,PROXY
DOMAIN-SUFFIX,marscode.com,PROXY

# 9. 海外流媒体 (Netflix / Disney+ / Spotify)
DOMAIN-SUFFIX,netflix.com,PROXY
DOMAIN-SUFFIX,netflix.net,PROXY
DOMAIN-SUFFIX,nflxvideo.net,PROXY
DOMAIN-SUFFIX,nflximg.net,PROXY
DOMAIN-SUFFIX,nflximg.com,PROXY
DOMAIN-SUFFIX,nflxext.com,PROXY
DOMAIN-SUFFIX,nflxso.net,PROXY
DOMAIN-SUFFIX,fast.com,PROXY
DOMAIN-SUFFIX,disneyplus.com,PROXY
DOMAIN-SUFFIX,disney-plus.net,PROXY
DOMAIN-SUFFIX,dssott.com,PROXY
DOMAIN-SUFFIX,bamgrid.com,PROXY
DOMAIN-SUFFIX,disneystreaming.com,PROXY
DOMAIN-SUFFIX,spotify.com,PROXY
DOMAIN-SUFFIX,scdn.co,PROXY
DOMAIN-SUFFIX,spoti.fi,PROXY
DOMAIN-SUFFIX,spotifycdn.com,PROXY

# 10. 国内公共 DNS 与国内 IP 直连
DOMAIN-SUFFIX,alidns.com,DIRECT
DOMAIN-SUFFIX,doh.pub,DIRECT
DOMAIN-SUFFIX,dot.pub,DIRECT
DOMAIN-SUFFIX,360.cn,DIRECT
DOMAIN-SUFFIX,onedns.net,DIRECT
IP-CIDR,223.5.5.5/32,DIRECT,no-resolve
IP-CIDR,223.6.6.6/32,DIRECT,no-resolve
IP-CIDR,119.29.29.29/32,DIRECT,no-resolve
IP-CIDR,1.12.12.12/32,DIRECT,no-resolve
IP-CIDR,120.53.53.53/32,DIRECT,no-resolve
IP-CIDR,180.76.76.76/32,DIRECT,no-resolve
IP-CIDR,114.114.114.114/32,DIRECT,no-resolve
GEOIP,CN,DIRECT

# 11. 其余海外流量兜底走代理
FINAL,PROXY
EOF
  ok "已生成: ${GEN_OUT_DIR}/shadowrocket_antileak.conf"

  cat > "${GEN_OUT_DIR}/claude-ip-guard.sh" <<'EOF'
#!/usr/bin/env bash
# Claude Code 启动前出口 IP 漂移守卫
# 用法:
#   chmod +x claude-ip-guard.sh
#   ./claude-ip-guard.sh --lock   # 锁定当前干净出口 IP 为基准
#   ./claude-ip-guard.sh          # 启动前检查 IP 是否漂移（漂移则返回非零并阻断）

set -euo pipefail
STATE_FILE="${HOME}/.claude_expected_ip"
CUR_IP=$(curl -4 -f -sS --max-time 6 https://api4.ipify.org | tr -d '[:space:]')

if [ -z "$CUR_IP" ]; then
  echo "[阻断] 无法检测当前出站 IPv4。" >&2
  exit 1
fi

if [ "${1:-}" = "--lock" ]; then
  printf "%s\n" "$CUR_IP" > "$STATE_FILE"
  echo "[已锁定] 基准出口 IP: ${CUR_IP} (${STATE_FILE})"
  exit 0
fi

if [ ! -f "$STATE_FILE" ]; then
  echo "[提示] 尚未锁定基准 IP，请先执行: $0 --lock (当前 IP: ${CUR_IP})" >&2
  exit 1
fi

EXP_IP=$(tr -d '[:space:]' < "$STATE_FILE")
if [ "$CUR_IP" != "$EXP_IP" ]; then
  echo "[阻断] 检测到出口 IP 发生漂移！期望=${EXP_IP}, 当前=${CUR_IP}" >&2
  echo "[阻断] 已中止操作以防出口跳变。" >&2
  exit 2
fi

echo "[通过] 当前出口 IP 与锁定基准一致: ${CUR_IP}"
EOF
  chmod +x "${GEN_OUT_DIR}/claude-ip-guard.sh" 2>/dev/null || true
  ok "已生成: ${GEN_OUT_DIR}/claude-ip-guard.sh"

  echo ""
  info "浏览器防漏建议 (Chrome/Edge): 安装 'WebRTC Protect' 扩展并选择 'Disable non-proxied UDP'。"
}

show_menu() {
  clear 2>/dev/null || true
  printf '\n'
  print_cateacc_logo
  printf '\n'
  printf "  ${CYAN}猫e/acc (CatEacc)${R} ${DIM}· 网络环境体检与防漏工具 ${YELLOW}${VERSION}${R}\n"
  printf "  ${GREEN}──────────────────────────────────────────────────────────${R}\n"
  printf "  ${SKY}GitHub:${R}   ${CYAN}https://github.com/CatEacc/vps-ip-check${R}\n"
  printf "  ${SKY}Channel:${R}  ${CYAN}https://t.me/CatCryptoMaster${R}\n"
  printf "  ${GREEN}──────────────────────────────────────────────────────────${R}\n\n"
  printf "  ${WHITE}请选择功能：${R}\n"
  printf "  ${GREEN}[1]${R} ${WHITE}出口 IP 原生库体检 & 海外平台可达性探测${R} ${CYAN}(ipinfo / IP2Location / RDAP / ip-api / ipapi.is)${R}\n"
  printf "  ${GREEN}[2]${R} ${WHITE}中转 VPS 服务端配置漏流审计${R} ${SKY}(专扫 3x-ui / Xray / sing-box 漏 STUN / 未绑落地)${R}\n"
  printf "  ${GREEN}[3]${R} ${WHITE}Claude 遥测排查 (OTLP 4317/4318 / Datadog) & 关闭非必要上报${R}\n"
  printf "  ${GREEN}[4]${R} ${WHITE}换号前一键备份并清理旧号本地 / Desktop 残留缓存${R} ${YELLOW}(防关联旧设备)${R}\n"
  printf "  ${GREEN}[5]${R} ${WHITE}生成多端防泄漏规则 (v2rayNG / Mihomo / Shadowrocket) & IP 漂移守卫${R}\n"
  printf "  ${GREEN}[6]${R} ${WHITE}一键全套排查 (1 + 2 + 3)${R}\n"
  printf "  ${GREEN}[0]${R} ${DIM}退出${R}\n\n"
  read -r -p "$(printf "${YELLOW}  请输入编号 [0-6]: ${R}")" choice || exit 0
  case "$choice" in
    1) run_ip_audit ;;
    2) run_relay_audit ;;
    3) run_claude_clean ;;
    4) RESET_AUTH=1; run_claude_clean ;;
    5) run_generator ;;
    6) run_ip_audit; run_relay_audit; run_claude_clean ;;
    0) exit 0 ;;
    *) echo "  无效选择。" ;;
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
printf -- "  ${CYAN}本工具由 猫e/acc (CatEacc) 维护提供${R}\n"
printf -- "  ${SKY}TG 频道:${R} ${CYAN}https://t.me/CatCryptoMaster${R}\n"
