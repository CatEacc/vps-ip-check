<#
.SYNOPSIS
  CatEacc vps-ip-check (Windows PowerShell)
.DESCRIPTION
  Chinese UI with CatEacc gradient banner for Windows irm | iex execution.
  Save as UTF-8 WITHOUT BOM so irm https://.../check.ps1 | iex executes cleanly on PowerShell 5.1+.
#>

param(
  [string]$Proxy = "",
  [switch]$Clean = $false,
  [switch]$ResetAuth = $false
)

$ErrorActionPreference = "SilentlyContinue"
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}
$ua = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"

function Show-CatEaccBanner {
  $lines = @(
    '   ______      __  ______               ',
    '  / ____/___ _/ /_/ ____/___ ___________',
    ' / /   / __ `/ __/ __/ / __ `/ ___/ ___/',
    '/ /___/ /_/ / /_/ /___/ /_/ / /__/ /__  ',
    '\____/\__,_/\__/_____/\__,_/\___/\___/  '
  )
  $colors = @("Green", "Green", "Cyan", "Yellow", "Yellow", "Magenta", "Magenta")
  Write-Host ""
  foreach ($line in $lines) {
    $padded = $line.PadRight(42, ' ')
    Write-Host -NoNewline "  "
    for ($i = 0; $i -lt 7; $i++) {
      $seg = $padded.Substring($i * 6, 6)
      Write-Host -NoNewline $seg -ForegroundColor $colors[$i]
    }
    Write-Host ""
  }
  Write-Host ""
  Write-Host -NoNewline "  猫e/acc (CatEacc)" -ForegroundColor Cyan
  Write-Host " · 网络防漏体检与 Claude 遥测/缓存净化工具 v1.1.0" -ForegroundColor Gray
  Write-Host "  ──────────────────────────────────────────────────────────" -ForegroundColor Green
  Write-Host -NoNewline "  GitHub:  " -ForegroundColor Blue
  Write-Host "https://github.com/CatEacc/vps-ip-check" -ForegroundColor Cyan
  Write-Host -NoNewline "  Channel: " -ForegroundColor Blue
  Write-Host "https://t.me/CatCryptoMaster" -ForegroundColor Cyan
  Write-Host "  ──────────────────────────────────────────────────────────" -ForegroundColor Green
}

function Write-Pass($m) { Write-Host "  [通过] $m" -ForegroundColor Green }
function Write-Warn($m) { Write-Host "  [注意] $m" -ForegroundColor Yellow }
function Write-Fail($m) { Write-Host "  [异常] $m" -ForegroundColor Red }
function Write-Info($m) { Write-Host "  [信息] $m" -ForegroundColor Cyan }
function Write-Hr()     { Write-Host "  ──────────────────────────────────────────────────────────" -ForegroundColor Green }

function Invoke-WebText($url, [switch]$UseV4, [switch]$UseV6) {
  $args = @("-sS", "--max-time", "10", "-A", $ua)
  if ($UseV4) { $args += "-4" }
  if ($UseV6) { $args += "-6" }
  if ($Proxy) { $args += @("--proxy", $Proxy) }
  $args += $url
  return (& curl.exe @args 2>$null) -join "`n"
}

Show-CatEaccBanner

Write-Host ""
Write-Host "  [1/5] 出口 IPv4 / IPv6 与 PTR 反向解析" -ForegroundColor White
Write-Hr
$ipv4 = (Invoke-WebText "https://api.ipify.org" -UseV4).Trim()
$ipv6 = (Invoke-WebText "https://api64.ipify.org" -UseV6).Trim()

if (-not $ipv4) {
  Write-Fail "无法获取出站 IPv4 地址，请检查代理/TUN 连接。"
  exit 1
}
Write-Info "出站 IPv4   : $ipv4"
if ($ipv6 -and ($ipv6 -ne $ipv4)) {
  Write-Warn "出站 IPv6   : $ipv6 (当前存在 IPv6 出口，如无需双栈建议关闭 IPv6 防意外泄漏)"
} else {
  Write-Pass "出站 IPv6   : 未启用 / 无 IPv6 泄漏"
}

try {
  $ptr = [System.Net.Dns]::GetHostEntry($ipv4).HostName
  if ($ptr -and $ptr -ne $ipv4) {
    Write-Info "PTR 反向解析: $ptr"
  } else {
    Write-Info "PTR 反向解析: 无记录"
  }
} catch {
  Write-Info "PTR 反向解析: 无记录"
}

Write-Host ""
Write-Host "  [2/5] 海外原生数据库交叉查询 (ipinfo + IP2Location + RDAP + ip-api + ipapi.is)" -ForegroundColor White
Write-Hr
try {
  $info = Invoke-WebText "https://ipinfo.io/$ipv4/json" | ConvertFrom-Json
  if ($info.ip) {
    Write-Info "ipinfo.io     : $($info.country), $($info.region), $($info.city) | $($info.org) | 时区=$($info.timezone)"
  }
} catch { Write-Info "ipinfo.io     : 暂不可用或触发限流" }

try {
  $l = Invoke-WebText "https://api.ip2location.io/?ip=$ipv4" | ConvertFrom-Json
  if ($l.ip) {
    Write-Info "IP2Location   : $($l.country_code), $($l.region_name), $($l.city_name) | AS$($l.asn) ($($l.as)) | is_proxy=$($l.is_proxy)"
  }
} catch { Write-Info "IP2Location   : 暂不可用或触发限流" }

try {
  $rdapArgs = @("-sSL", "--max-time", "10", "-A", "CatEacc-IP-Check/1.1", "-H", "Accept: application/rdap+json, application/json")
  if ($Proxy) { $rdapArgs += @("--proxy", $Proxy) }
  $rdapArgs += "https://rdap.org/ip/$ipv4"
  $r = ((& curl.exe @rdapArgs 2>$null) -join "`n") | ConvertFrom-Json
  if ($r.handle -or $r.name) {
    $regFn = ""
    if ($r.entities) {
      foreach ($e in $r.entities) {
        if ($e.vcardArray -and $e.vcardArray.Count -gt 1) {
          foreach ($item in $e.vcardArray[1]) {
            if ($item -is [array] -and $item.Count -ge 4 -and $item[0] -eq "fn" -and $item[3]) {
              $regFn = $item[3]; break
            }
          }
        }
        if ($regFn) { break }
      }
    }
    Write-Info "RIR 官方 RDAP : $($r.handle) ($($r.name)) | 类型=$($r.type) | 注册商=$regFn"
  }
} catch { Write-Info "RIR 官方 RDAP : 暂不可用或触发限流" }

try {
  $c = Invoke-WebText "http://ip-api.com/json/${ipv4}?fields=status,country,countryCode,regionName,city,isp,org,as,hosting,proxy,mobile,query" | ConvertFrom-Json
  if ($c.status -eq "success") {
    Write-Info "ip-api.com    : $($c.countryCode), $($c.regionName), $($c.city) | ISP=$($c.isp) | Org=$($c.org) | $($c.as)"
    Write-Info "ip-api.com    : 标记 -> hosting=$($c.hosting), proxy=$($c.proxy), mobile=$($c.mobile)"
  }
} catch { Write-Info "ip-api.com    : 暂不可用或触发限流" }

try {
  $api = Invoke-WebText "https://api.ipapi.is/?q=$ipv4" | ConvertFrom-Json
  if ($api.ip) {
    $asnStr = if ($api.asn -is [string]) { $api.asn } else { "AS$($api.asn.asn) ($($api.asn.org))" }
    $compStr = if ($api.company -is [string]) { $api.company } else { "$($api.company.name)" }
    Write-Info "ipapi.is      : $asnStr | 所属公司=$compStr"
  }
} catch { Write-Info "ipapi.is      : 暂不可用或触发限流" }

Write-Host ""
Write-Host "  [3/5] 海外平台可达性与地区定位探测" -ForegroundColor White
Write-Hr
$cfTrace = Invoke-WebText "https://www.cloudflare.com/cdn-cgi/trace"
$cfLoc = ($cfTrace -split "`n" | Where-Object { $_ -match '^loc=' }) -replace '^loc=', ''
$cfColo = ($cfTrace -split "`n" | Where-Object { $_ -match '^colo=' }) -replace '^colo=', ''
if ($cfLoc) {
  if ($cfLoc -in @("CN", "HK", "RU")) {
    Write-Fail "Cloudflare    : 地区=$cfLoc | 节点=$cfColo (受限地区)"
  } else {
    Write-Pass "Cloudflare    : 地区=$cfLoc | 节点=$cfColo"
  }
}

function Probe-Url($label, $url, [bool]$AllowCurlCf = $false) {
  $tmpH = [System.IO.Path]::GetTempFileName()
  $tmpB = [System.IO.Path]::GetTempFileName()
  $args = @("-sS", "--max-time", "10", "-A", $ua, "-D", $tmpH, "-o", $tmpB, "-w", "%{http_code}")
  if ($Proxy) { $args += @("--proxy", $Proxy) }
  $args += $url
  $code = (& curl.exe @args 2>$null)
  $hdr = Get-Content -Raw $tmpH -ErrorAction SilentlyContinue
  $body = Get-Content -Raw $tmpB -ErrorAction SilentlyContinue
  Remove-Item $tmpH, $tmpB -Force -ErrorAction SilentlyContinue
  if (-not $code -or $code -eq "000") {
    Write-Fail "$label : 连接超时或失败"
  } elseif ($code -eq "451" -or ($body -match 'App unavailable|unsupported_country|not available in your country')) {
    Write-Fail "$label : HTTP $code - 当前地区受限"
  } elseif (($hdr -match 'cf-mitigated:') -or ($body -match 'Just a moment\.\.\.')) {
    if ($AllowCurlCf) {
      Write-Info "$label : 可达 (HTTP $code, 非浏览器 curl 触发 CF JS 验证属正常现象)"
    } else {
      Write-Warn "$label : HTTP $code - 触发 Cloudflare 托管质询"
    }
  } elseif ($code -eq "429") {
    Write-Warn "$label : HTTP 429 (请求受限 / 高复用共享出口)"
  } else {
    Write-Pass "$label : 可达 (HTTP $code, 无地区限制)"
  }
}

Probe-Url "Claude 网页  " "https://claude.ai/login" $true
Probe-Url "Claude API   " "https://api.anthropic.com/" $false
Probe-Url "OpenAI 网页  " "https://chatgpt.com/" $true
Probe-Url "Meta / FB    " "https://www.facebook.com/" $false

Write-Host ""
Write-Host "  [4/5] Windows 本机防漏检查 (本地网卡 DNS / 浏览器 WebRTC 策略)" -ForegroundColor White
Write-Hr
$dnsServers = (Get-DnsClientServerAddress -AddressFamily IPv4 | Where-Object { $_.ServerAddresses.Count -gt 0 }).ServerAddresses | Select-Object -Unique
Write-Info "本机 IPv4 DNS: $($dnsServers -join ', ')"
$cnDns = $dnsServers | Where-Object { $_ -match '^(114\.114\.|223\.5\.|223\.6\.|119\.29\.|180\.76\.|111\.|112\.|183\.|202\.|218\.|221\.)' }
if ($cnDns) {
  Write-Warn "本机网卡发现国内 DNS ($($cnDns -join ', '))。请确保客户端已开 TUN + Fake-IP 防 DNS 泄漏。"
} else {
  Write-Pass "本机 IPv4 网卡未发现明显国内运营商 DNS。"
}

$chromePol = (Get-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Google\Chrome" -Name "WebRtcIPHandlingPolicy" -ErrorAction SilentlyContinue).WebRtcIPHandlingPolicy
$edgePol   = (Get-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Edge" -Name "WebRtcIPHandlingPolicy" -ErrorAction SilentlyContinue).WebRtcIPHandlingPolicy
if ($chromePol -eq "disable_non_proxied_udp" -or $edgePol -eq "disable_non_proxied_udp") {
  Write-Pass "系统已强制生效 WebRtcIPHandlingPolicy=disable_non_proxied_udp 策略。"
} else {
  Write-Warn "未检测到系统级 WebRTC 策略，建议在 Chrome/Edge 安装 WebRTC Protect 扩展并选 Disable non-proxied UDP。"
}

Write-Host ""
Write-Host "  [5/5] Claude 遥测审计 (OTLP 4317/4318 / Datadog) 与本地缓存" -ForegroundColor White
Write-Hr
$otlpVars = @("CLAUDE_CODE_ENABLE_TELEMETRY", "OTEL_EXPORTER_OTLP_ENDPOINT", "OTEL_EXPORTER_OTLP_METRICS_ENDPOINT", "OTEL_EXPORTER_OTLP_LOGS_ENDPOINT")
$foundOtlp = $false
foreach ($v in $otlpVars) {
  $val = [Environment]::GetEnvironmentVariable($v)
  if ($val) {
    Write-Warn "检测到 OTLP 环境变量: $v=$val (通常走 TCP 4317/4318 上报指标)"
    $foundOtlp = $true
  }
}
if (-not $foundOtlp) { Write-Pass "未检测到 OTLP 自定义遥测环境变量。" }

$claudeDir = Join-Path $env:USERPROFILE ".claude"
$settingsPath = Join-Path $claudeDir "settings.json"
$claudeJson = Join-Path $env:USERPROFILE ".claude.json"
$desktopPaths = @(
  (Join-Path $env:APPDATA "Claude"),
  (Join-Path $env:LOCALAPPDATA "Packages\Claude_pzs8sxrjxfjjc\LocalCache\Roaming\Claude"),
  (Join-Path $env:LOCALAPPDATA "Claude"),
  (Join-Path $env:LOCALAPPDATA "AnthropicClaude")
)
$foundDesktopPaths = $desktopPaths | Where-Object { Test-Path $_ }

function Write-Utf8NoBom($path, $text) {
  [IO.File]::WriteAllText($path, $text, (New-Object System.Text.UTF8Encoding($false)))
}

if ($Clean) {
  New-Item -ItemType Directory -Force -Path $claudeDir | Out-Null
  $cfg = [PSCustomObject]@{}
  if (Test-Path $settingsPath) {
    try {
      $rawJson = (Get-Content -Raw -Encoding UTF8 $settingsPath).TrimStart([char]0xFEFF)
      if ($rawJson) { $cfg = $rawJson | ConvertFrom-Json }
    } catch {
      $cfg = [PSCustomObject]@{}
    }
    if (-not $cfg) { $cfg = [PSCustomObject]@{} }
  }
  if (-not ($cfg.PSObject.Properties.Name -contains "env") -or -not $cfg.env) {
    $cfg | Add-Member -NotePropertyName "env" -NotePropertyValue ([PSCustomObject]@{}) -Force
  }
  foreach ($k in @("CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC", "DISABLE_TELEMETRY", "DISABLE_ERROR_REPORTING")) {
    $cfg.env | Add-Member -NotePropertyName $k -NotePropertyValue "1" -Force
  }
  Write-Utf8NoBom $settingsPath (($cfg | ConvertTo-Json -Depth 10) + "`n")
  Write-Pass "已写入 CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1 切断非必要遥测 -> $settingsPath"

  if ($ResetAuth) {
    $running = Get-Process -Name "Claude" -ErrorAction SilentlyContinue
    if ($running) {
      Write-Warn "检测到 Claude.exe 仍在运行！请先从托盘 Quit 并在任务管理器结束所有 Claude.exe 进程再重试。"
    }
    $ts = Get-Date -Format "yyyyMMdd_HHmmss"
    $bakDir = Join-Path $env:USERPROFILE ".claude_backup_$ts"
    New-Item -ItemType Directory -Force -Path $bakDir | Out-Null
    if (Test-Path $claudeJson) {
      Copy-Item $claudeJson (Join-Path $bakDir "dot_claude.json") -Force
      try {
        $rawCj = (Get-Content -Raw -Encoding UTF8 $claudeJson).TrimStart([char]0xFEFF)
        $cj = $rawCj | ConvertFrom-Json
        foreach ($k in @("oauthAccount", "userID", "anonymousId", "cachedStatsigGates", "cachedGrowthBookFeatures")) {
          if ($cj.PSObject.Properties.Name -contains $k) {
            $cj.PSObject.Properties.Remove($k)
          }
        }
        Write-Utf8NoBom $claudeJson (($cj | ConvertTo-Json -Depth 10) + "`n")
        Write-Pass "已剥离旧账号/设备标识 -> $claudeJson"
      } catch {}
    }
    foreach ($sub in @("statsig", "todos", "shell-snapshots", "debug", ".credentials.json")) {
      $p = Join-Path $claudeDir $sub
      if (Test-Path $p) { Move-Item $p $bakDir -Force }
    }
    $idx = 0
    foreach ($dp in $foundDesktopPaths) {
      $idx++
      try {
        Move-Item $dp (Join-Path $bakDir "Claude_Desktop_$idx") -Force -ErrorAction Stop
        Write-Pass "已移出桌面端缓存: $dp"
      } catch {
        Write-Fail "移动 $dp 失败（请先彻底结束 Claude.exe 进程后再重试）。"
      }
    }
    Write-Pass "旧环境完整备份已保存在: $bakDir"
    Write-Info "浏览器提醒: 重登新号前请顺手清除 claude.ai、anthropic.com、clau.de 的站点数据与 Cookie。"
  }
} else {
  if (Test-Path $settingsPath) {
    $rawS = Get-Content -Raw -Encoding UTF8 $settingsPath
    if ($rawS -match 'CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC') {
      Write-Pass "Claude 非必要遥测已在 $settingsPath 中锁定关闭。"
    } else {
      Write-Warn "$settingsPath 尚未设置 CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC（可带 -Clean 参数自动注入）。"
    }
  } else {
    Write-Info "本机尚无 $settingsPath（如需锁定关闭遥测可带 -Clean 运行）。"
  }
  if ((Test-Path $claudeJson) -or ($foundDesktopPaths.Count -gt 0)) {
    Write-Info "检测到本机存在 Claude 登录/桌面缓存 ($($foundDesktopPaths -join '; '))。换新号请使用: -Clean -ResetAuth"
  }
}

Write-Host ""
Write-Host "  本工具由 猫e/acc (CatEacc) 维护提供" -ForegroundColor Cyan
Write-Host -NoNewline "  TG 频道: " -ForegroundColor Blue
Write-Host "https://t.me/CatCryptoMaster" -ForegroundColor Cyan
