#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

if ! command -v docker >/dev/null 2>&1; then
    echo "[ERROR] Docker 未安装，请先安装 Docker Desktop: https://www.docker.com/products/docker-desktop/"
    exit 1
fi
if ! docker info >/dev/null 2>&1; then
    echo "[ERROR] Docker 服务未运行，请先启动 Docker Desktop。"
    exit 1
fi

read -rp "请输入本机代理混合端口 (v2rayN 默认 10808 / Clash 默认 7890，回车默认 10808): " P_PORT
P_PORT="${P_PORT:-10808}"
read -rp "请输入本地访问网页端口 (回车默认 3000): " UI_PORT
UI_PORT="${UI_PORT:-3000}"
read -rp "请输入隔离容器锁定时区 (回车默认 America/Los_Angeles): " SB_TZ
SB_TZ="${SB_TZ:-America/Los_Angeles}"

cat > .env <<EOF
PROXY_HOST=host.docker.internal
PROXY_PORT=${P_PORT}
SANDBOX_UI_PORT=${UI_PORT}
SANDBOX_TZ=${SB_TZ}
EOF

echo "[1/2] 正在启动双容器零泄露沙箱（请确保客户端已开启 Allow LAN / 允许局域网连接）..."
docker compose up -d --build
echo "[2/2] 启动完成！请在浏览器打开: http://127.0.0.1:${UI_PORT}"
