@echo off
chcp 65001 >nul
title Claude 双容器零泄露隔离沙箱 - 一键启动 (CatEacc)

echo ============================================================
echo   CatEacc · Claude 双容器零泄露隔离沙箱 (Docker Kill Switch)
echo ============================================================
echo.

where docker >nul 2>nul
if errorlevel 1 (
    echo [未检测到 Docker] 请先安装 Docker Desktop（免费）：
    echo   1. 官网下载：https://www.docker.com/products/docker-desktop/
    echo   2. 管理员终端安装到 D 盘：
    echo      winget install -e --id Docker.DockerDesktop --custom "install --accept-license --installation-dir=D:\Docker\Program --wsl-default-data-root=D:\Docker\Data"
    echo.
    pause
    exit /b 1
)

docker info >nul 2>nul
if errorlevel 1 (
    echo [Docker 未运行] 请先打开桌面上的 Docker Desktop，等左下角变绿后再双击本脚本。
    echo.
    pause
    exit /b 1
)

echo 请选择沙箱联网模式：
echo   [1] 粘贴一条 vless:// 节点链接（强烈推荐！内置 Xray 100%% 纯全局走海外，彻底脱离本机分流）
echo   [2] 连接本机代理软件端口（如 v2rayN 10808 / Clash 7890）
echo.
set "MODE=1"
set /p "MODE=请输入模式编号 (直接回车默认 1): "
if "%MODE%"=="" set "MODE=1"

set "V_URI="
set "P_PORT=10808"

if "%MODE%"=="1" (
    set /p "V_URI=请粘贴 vless:// 节点链接并回车: "
) else (
    set /p "P_PORT=请输入本机代理混合端口 (v2rayN 默认 10808 / Clash 默认 7890，回车默认 10808): "
    if "%P_PORT%"=="" set "P_PORT=10808"
)

set "UI_PORT=3000"
set /p "UI_PORT=请输入本地访问网页端口 (直接回车默认 3000): "
if "%UI_PORT%"=="" set "UI_PORT=3000"

set "SB_TZ=America/Los_Angeles"
set /p "SB_TZ=请输入隔离容器锁定时区 (直接回车默认 America/Los_Angeles): "
if "%SB_TZ%"=="" set "SB_TZ=America/Los_Angeles"

(
    echo VLESS_URI=%V_URI%
    echo PROXY_HOST=host.docker.internal
    echo PROXY_PORT=%P_PORT%
    echo SANDBOX_UI_PORT=%UI_PORT%
    echo SANDBOX_TZ=%SB_TZ%
) > "%~dp0.env"

echo.
echo [1/2] 正在构建并启动双容器零泄露沙箱...
cd /d "%~dp0"
docker compose up -d --build
if errorlevel 1 (
    echo.
    echo [启动失败] 请检查上方报错信息或确认 Docker Desktop 处于运行状态。
    pause
    exit /b 1
)

echo.
echo [2/2] 启动成功！
echo       本地安全入口：http://127.0.0.1:%UI_PORT%
echo       验证方法：在沙箱内打开 iplark.com，仅显示唯一美国 IP 且零 IPv6 出口。
echo.
start "" "http://127.0.0.1:%UI_PORT%"
pause
