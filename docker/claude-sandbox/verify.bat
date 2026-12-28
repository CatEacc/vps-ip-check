@echo off
chcp 65001 >nul
set "BAT_FILE=%~f0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$c=[System.IO.File]::ReadAllText($env:BAT_FILE,[System.Text.Encoding]::UTF8); $i=$c.LastIndexOf('#__PS_START__'); Invoke-Expression $c.Substring($i)"
exit /b %errorlevel%
#__PS_START__
[Console]::InputEncoding  = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$Host.UI.RawUI.WindowTitle = "Windows PowerShell"
try { $Host.UI.RawUI.BackgroundColor = "Black"; Clear-Host } catch {}

if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    foreach ($dir in @("D:\Docker\Program\resources\bin", "C:\Program Files\Docker\Docker\resources\bin")) {
        if (Test-Path (Join-Path $dir "docker.exe")) { $env:PATH = "$dir;$env:PATH"; break }
    }
}

function Show-CatEaccBanner {
    $lines = @(
        '   ______      __  ______               ',
        '  / ____/___ _/ /_/ ____/___ ___________',
        ' / /   / __ `/ __/ __/ / __ `/ ___/ ___/',
        '/ /___/ /_/ / /_/ /___/ /_/ / /__/ /__  ',
        '\____/\__,_/\__/_____/\__,_/\___/\___/  '
    )
    $colors = @("Green", "Green", "Cyan", "Cyan", "Yellow", "Magenta", "Magenta")
    Write-Host ""
    foreach ($line in $lines) {
        $padded = $line.PadRight(42, ' ')
        Write-Host -NoNewline "  "
        for ($i = 0; $i -lt 7; $i++) {
            Write-Host -NoNewline ($padded.Substring($i * 6, 6)) -ForegroundColor $colors[$i]
        }
        Write-Host ""
    }
    Write-Host ""
    Write-Host -NoNewline "  猫e/acc (CatEacc)" -ForegroundColor Cyan
    Write-Host " · ZeroLeak Docker 双容器物理断网锁一键验收" -ForegroundColor White
    Write-Host "  ──────────────────────────────────────────────────────────" -ForegroundColor Green
    Write-Host -NoNewline "  GitHub:  " -ForegroundColor Yellow
    Write-Host "https://github.com/CatEacc/ZeroLeak" -ForegroundColor Cyan
    Write-Host -NoNewline "  Channel: " -ForegroundColor Yellow
    Write-Host "https://t.me/CatCryptoMaster" -ForegroundColor Cyan
    Write-Host "  ──────────────────────────────────────────────────────────" -ForegroundColor Green
    Write-Host ""
}

Show-CatEaccBanner
$allOk = $true
$scriptDir = Split-Path -Parent $env:BAT_FILE
Set-Location -LiteralPath $scriptDir

# 动态解析当前目录 compose 项目容器（服务名 proxy-gate / claude-box），禁止回退全局容器名防止多开串检
$gateCid = ((docker compose ps -q proxy-gate 2>$null) | Select-Object -First 1)
$boxCid  = ((docker compose ps -q claude-box 2>$null) | Select-Object -First 1)
$gateRef = if ($gateCid) { $gateCid.Trim() } else { "" }
$boxRef  = if ($boxCid) { $boxCid.Trim() } else { "" }

Write-Host "  [1/4] 检查双容器运行状态" -ForegroundColor Yellow
$gateStatus = if ($gateRef) { (docker inspect -f "{{.State.Status}}" $gateRef 2>$null) } else { "stopped" }
$boxStatus  = if ($boxRef) { (docker inspect -f "{{.State.Status}}" $boxRef 2>$null) } else { "stopped" }
if ($gateStatus -eq "running" -and $boxStatus -eq "running") {
    Write-Host "  [通过] 守门员容器与隔离浏览器均运行中" -ForegroundColor Green
} else {
    Write-Host "  [失败] 容器未启动（请先双击 start.bat 启动沙箱）" -ForegroundColor Red
    $allOk = $false
}
Write-Host ""

Write-Host "  [2/4] 测试物理断网锁（强行绕过代理直连 1.1.1.1）" -ForegroundColor Yellow
docker exec $gateRef curl -s --noproxy "*" --max-time 3 https://1.1.1.1 *> $null
$directCode = $LASTEXITCODE
if ($directCode -eq 28 -or $directCode -eq 7) {
    Write-Host "  [通过] 直连请求已被 iptables OUTPUT DROP 物理掐死 (exit $directCode，0 字节泄露)" -ForegroundColor Green
} else {
    Write-Host "  [失败] 直连未被拦截 (exit $directCode)，请检查守门员日志" -ForegroundColor Red
    $allOk = $false
}
Write-Host ""

Write-Host "  [3/4] 检测沙箱海外代理出口与运营商" -ForegroundColor Yellow
$exitIp = ((docker exec $gateRef curl -fsS --proxy http://127.0.0.1:10809 --max-time 10 https://ipinfo.io/ip 2>$null) -join "").Trim()
$org = ((docker exec $gateRef curl -fsS --proxy http://127.0.0.1:10809 --max-time 10 https://ipinfo.io/org 2>$null) -join "").Trim()
if ($exitIp -match '^[0-9a-fA-F:.]+$' -and $org) {
    Write-Host "  [通过] 出口 IP：$exitIp | 运营商：$org" -ForegroundColor Green
} else {
    Write-Host "  [失败] 无法通过容器内代理获取有效海外出口 IP，请检查节点链接是否有效" -ForegroundColor Red
    $allOk = $false
}
Write-Host ""

Write-Host "  [4/4] 检测国内测速站视角（验证国内网站同样 0 泄露）" -ForegroundColor Yellow
$cnProbe = ((docker exec $gateRef curl -fsS --proxy http://127.0.0.1:10809 --max-time 10 https://myip.ipip.net 2>$null) -join "").Trim()
if ($cnProbe) {
    Write-Host "  [通过] $cnProbe" -ForegroundColor Green
} else {
    Write-Host "  [提示] 国内探针超时，不影响海外使用" -ForegroundColor Yellow
}
Write-Host ""

$uiPort = "3000"
$envFile = Join-Path $scriptDir ".env"
if (Test-Path $envFile) {
    $pLine = Get-Content -LiteralPath $envFile -Encoding UTF8 | Where-Object { $_ -match '^SANDBOX_UI_PORT=' } | Select-Object -First 1
    if ($pLine) {
        $pVal = ($pLine -replace '^SANDBOX_UI_PORT=', '').Trim().Trim("'").Trim('"')
        if ($pVal -match '^\d+$') { $uiPort = $pVal }
    }
}

Write-Host "  === 综合验收结论 ===" -ForegroundColor Yellow
Write-Host "  ──────────────────────────────────────────────────────────" -ForegroundColor Green
if ($allOk) {
    Write-Host "  [通过] 物理断网锁与零泄露全部生效！打开 http://127.0.0.1:$uiPort 安心使用" -ForegroundColor Green
} else {
    Write-Host "  [失败] 存在未通过项，请先排查上方红色提示再登录高价值账号" -ForegroundColor Red
}
Write-Host ""
Write-Host "  本工具由 猫e/acc (CatEacc) 维护提供" -ForegroundColor Cyan
Write-Host "  TG 频道: https://t.me/CatCryptoMaster" -ForegroundColor Cyan
Write-Host ""
Read-Host "  按回车键关闭窗口"
if (-not $allOk) { exit 1 }
