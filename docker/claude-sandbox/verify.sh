#!/usr/bin/env bash
set -u

echo "============================================================"
echo "  ZeroLeak · Docker 双容器物理断网锁 一键防漏验收"
echo "============================================================"
echo ""

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR" || exit 1
ALL_OK=1

# 动态解析当前目录 compose 项目容器（兼容多开实例），回退默认容器名
GATE_CID=$(docker compose ps -q proxy-gate 2>/dev/null | head -n1 || true)
BOX_CID=$(docker compose ps -q browser 2>/dev/null | head -n1 || true)
GATE_REF="${GATE_CID:-claude-proxy-gate}"
BOX_REF="${BOX_CID:-claude-sandbox-browser}"

echo "[1/4] 检查双容器运行状态..."
GATE_ST=$(docker inspect -f "{{.State.Status}}" "$GATE_REF" 2>/dev/null || echo "stopped")
BOX_ST=$(docker inspect -f "{{.State.Status}}" "$BOX_REF" 2>/dev/null || echo "stopped")
if [[ "$GATE_ST" == "running" && "$BOX_ST" == "running" ]]; then
    echo "  [通过] 守门员容器与隔离浏览器均运行中"
else
    echo "  [失败] 容器未启动（请先运行 bash start.sh 启动沙箱）"
    ALL_OK=0
fi
echo ""

echo "[2/4] 测试物理断网锁（强行绕过代理直连 1.1.1.1，必须被掐死）..."
docker exec "$GATE_REF" curl -s --noproxy "*" --max-time 3 https://1.1.1.1 >/dev/null 2>&1
DIRECT_CODE=$?
if [[ "$DIRECT_CODE" -eq 28 || "$DIRECT_CODE" -eq 7 ]]; then
    echo "  [通过] 直连请求已被 iptables OUTPUT DROP 物理掐死 (exit ${DIRECT_CODE}，0 字节泄露)"
else
    echo "  [失败] 直连未被拦截 (exit ${DIRECT_CODE})，请检查守门员日志"
    ALL_OK=0
fi
echo ""

echo "[3/4] 检测沙箱出口 IP 与运营商..."
EXIT_IP=$(docker exec "$GATE_REF" curl -fsS --proxy http://127.0.0.1:10809 --max-time 10 https://ipinfo.io/ip 2>/dev/null | tr -d '\r\n ' || true)
ORG=$(docker exec "$GATE_REF" curl -fsS --proxy http://127.0.0.1:10809 --max-time 10 https://ipinfo.io/org 2>/dev/null | tr -d '\r\n' || true)
if [[ -n "$EXIT_IP" && "$EXIT_IP" =~ ^[0-9a-fA-F:.]+$ && -n "$ORG" ]]; then
    echo "  [通过] 出口 IP：${EXIT_IP} | 运营商：${ORG}"
else
    echo "  [失败] 无法通过容器内代理获取有效海外出口 IP，请检查节点链接是否有效"
    ALL_OK=0
fi
echo ""

echo "[4/4] 检测国内测速站视角（验证国内网站也看不到真实宽带）..."
CN_PROBE=$(docker exec "$GATE_REF" curl -fsS --proxy http://127.0.0.1:10809 --max-time 10 https://myip.ipip.net 2>/dev/null | tr -d '\r\n' || true)
if [[ -n "$CN_PROBE" ]]; then
    echo "  [通过] ${CN_PROBE}"
else
    echo "  [提示] 国内探针超时，不影响海外使用"
fi
echo ""

UI_PORT="3000"
if [[ -f "${SCRIPT_DIR}/.env" ]]; then
    PARSED_PORT="$(grep -E '^SANDBOX_UI_PORT=' "${SCRIPT_DIR}/.env" | head -n1 | cut -d= -f2- | tr -d "'\" \r")"
    if [[ "$PARSED_PORT" =~ ^[0-9]+$ ]]; then UI_PORT="$PARSED_PORT"; fi
fi

if [[ "$ALL_OK" -eq 1 ]]; then
    echo "============================================================"
    echo "  全部验收通过！断网锁已生效，打开 http://127.0.0.1:${UI_PORT} 安心使用"
    echo "============================================================"
else
    echo "============================================================"
    echo "  存在未通过项，请先排查上方提示再登录高价值账号"
    echo "============================================================"
    exit 1
fi
