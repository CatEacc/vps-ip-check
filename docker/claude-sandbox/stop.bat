@echo off
chcp 65001 >nul
cd /d "%~dp0"
echo 正在停止并清理 Claude 双容器零泄露沙箱（登录缓存保留在 data/ 目录）...
docker compose down
echo 已停止。
pause
