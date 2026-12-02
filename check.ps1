<#
.SYNOPSIS
  vps-ip-check (Windows PowerShell) - Local Client Leak, Telemetry Hygiene & Objective IP Probe
.DESCRIPTION
  Checks:
    1. Outbound IPv4 / IPv6 leak & PTR reverse DNS
    2. Objective network metadata (ipinfo.io + ip-api.com + ipapi.is)
    3. Platform reachability & geolocation probe (Cloudflare, Claude, OpenAI, Meta)
    4. Windows local leak hygiene (CN DNS on adapters, Chrome/Edge WebRTC policy)
    5. Claude Code OTLP (4317/4318) audit, Datadog/non-essential telemetry lock, and optional banned-cache reset
.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\check.ps1
  powershell -ExecutionPolicy Bypass -File .\check.ps1 -Proxy "http://127.0.0.1:7890"
  powershell -ExecutionPolicy Bypass -File .\check.ps1 -Clean
  powershell -ExecutionPolicy Bypass -File .\check.ps1 -Clean -ResetAuth
#>

param(
  [string]$Proxy = "",
  [switch]$Clean = $false,
  [switch]$ResetAuth = $false
)

$ErrorActionPreference = "SilentlyContinue"
$ua = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"

function Write-Pass($m) { Write-Host "[PASS] $m" -ForegroundColor Green }
function Write-Warn($m) { Write-Host "[WARN] $m" -ForegroundColor Yellow }
function Write-Fail($m) { Write-Host "[FAIL] $m" -ForegroundColor Red }
function Write-Info($m) { Write-Host "[INFO] $m" -ForegroundColor Cyan }

function Invoke-WebText($url, [switch]$UseV4, [switch]$UseV6) {
  $args = @("-sS", "--max-time", "10", "-A", $ua)
  if ($UseV4) { $args += "-4" }
  if ($UseV6) { $args += "-6" }
  if ($Proxy) { $args += @("--proxy", $Proxy) }
  $args += $url
  return (& curl.exe @args 2>$null) -join "`n"
}

Write-Host ""
Write-Host "  CatEacc | vps-ip-check v1.1.0 (Windows)" -ForegroundColor Cyan
Write-Host "  TG Channel: https://t.me/CatCryptoMaster" -ForegroundColor Cyan
Write-Host "=== [1/5] Outbound IPv4 / IPv6 & PTR Info ===" -ForegroundColor White
$ipv4 = (Invoke-WebText "https://api.ipify.org" -UseV4).Trim()
$ipv6 = (Invoke-WebText "https://api64.ipify.org" -UseV6).Trim()

if (-not $ipv4) {
  Write-Fail "Failed to detect outbound IPv4. Check your proxy/TUN connection."
  exit 1
}
Write-Info "Outbound IPv4 : $ipv4"
if ($ipv6 -and ($ipv6 -ne $ipv4)) {
  Write-Warn "Outbound IPv6 : $ipv6 (IPv6 active; disable IPv6 on client to avoid unintended dual-stack leaks)"
} else {
  Write-Pass "Outbound IPv6 : None / Disabled"
}

try {
  $ptr = [System.Net.Dns]::GetHostEntry($ipv4).HostName
  if ($ptr -and $ptr -ne $ipv4) {
    Write-Info "PTR (rDNS)    : $ptr"
  } else {
    Write-Info "PTR (rDNS)    : None"
  }
} catch {
  Write-Info "PTR (rDNS)    : None"
}

Write-Host ""
Write-Host "=== [2/5] Western Network Metadata (ipinfo + IP2Location + RDAP + ip-api + ipapi.is) ===" -ForegroundColor White
try {
  $info = Invoke-WebText "https://ipinfo.io/$ipv4/json" | ConvertFrom-Json
  if ($info.ip) {
    Write-Info "ipinfo.io     : $($info.country), $($info.region), $($info.city) | $($info.org) | TZ=$($info.timezone)"
  }
} catch { Write-Info "ipinfo.io     : Unavailable / rate-limited" }

try {
  $l = Invoke-WebText "https://api.ip2location.io/?ip=$ipv4" | ConvertFrom-Json
  if ($l.ip) {
    Write-Info "IP2Location   : $($l.country_code), $($l.region_name), $($l.city_name) | AS$($l.asn) ($($l.as)) | is_proxy=$($l.is_proxy)"
  }
} catch { Write-Info "IP2Location   : Unavailable / rate-limited" }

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
    Write-Info "RIR RDAP      : $($r.handle) ($($r.name)) | type=$($r.type) | registrant=$regFn"
  }
} catch { Write-Info "RIR RDAP      : Unavailable / rate-limited" }

try {
  $c = Invoke-WebText "http://ip-api.com/json/${ipv4}?fields=status,country,countryCode,regionName,city,isp,org,as,hosting,proxy,mobile,query" | ConvertFrom-Json
  if ($c.status -eq "success") {
    Write-Info "ip-api.com    : $($c.countryCode), $($c.regionName), $($c.city) | ISP=$($c.isp) | Org=$($c.org) | $($c.as)"
    Write-Info "ip-api.com    : Flags -> hosting=$($c.hosting), proxy=$($c.proxy), mobile=$($c.mobile)"
  }
} catch { Write-Info "ip-api.com    : Unavailable / rate-limited" }

try {
  $api = Invoke-WebText "https://api.ipapi.is/?q=$ipv4" | ConvertFrom-Json
  if ($api.ip) {
    $asnStr = if ($api.asn -is [string]) { $api.asn } else { "AS$($api.asn.asn) ($($api.asn.org))" }
    $compStr = if ($api.company -is [string]) { $api.company } else { "$($api.company.name)" }
    Write-Info "ipapi.is      : $asnStr | Company=$compStr"
  }
} catch { Write-Info "ipapi.is      : Unavailable / rate-limited" }

Write-Host ""
Write-Host "=== [3/5] Platform Reachability & Geolocation Probe ===" -ForegroundColor White
$cfTrace = Invoke-WebText "https://www.cloudflare.com/cdn-cgi/trace"
$cfLoc = ($cfTrace -split "`n" | Where-Object { $_ -match '^loc=' }) -replace '^loc=', ''
$cfColo = ($cfTrace -split "`n" | Where-Object { $_ -match '^colo=' }) -replace '^colo=', ''
if ($cfLoc) {
  if ($cfLoc -in @("CN", "HK", "RU")) {
    Write-Fail "Cloudflare    : loc=$cfLoc | colo=$cfColo (restricted region)"
  } else {
    Write-Pass "Cloudflare    : loc=$cfLoc | colo=$cfColo"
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
    Write-Fail "$label : Connection failed / timeout"
  } elseif ($code -eq "451" -or ($body -match 'App unavailable|unsupported_country|not available in your country')) {
    Write-Fail "$label : HTTP $code - Region blocked"
  } elseif (($hdr -match 'cf-mitigated:') -or ($body -match 'Just a moment\.\.\.')) {
    if ($AllowCurlCf) {
      Write-Info "$label : Reachable (HTTP $code, CF JS challenge normal for non-browser curl TLS)"
    } else {
      Write-Warn "$label : HTTP $code - Cloudflare Managed Challenge triggered"
    }
  } elseif ($code -eq "429") {
    Write-Warn "$label : HTTP 429 (rate-limited / shared exit)"
  } else {
    Write-Pass "$label : Reachable (HTTP $code, no region block)"
  }
}

Probe-Url "Claude Web   " "https://claude.ai/login" $true
Probe-Url "Claude API   " "https://api.anthropic.com/" $false
Probe-Url "OpenAI Web   " "https://chatgpt.com/" $true
Probe-Url "Meta / FB    " "https://www.facebook.com/" $false

Write-Host ""
Write-Host "=== [4/5] Windows Local Leak Hygiene (DNS / WebRTC Policy) ===" -ForegroundColor White
$dnsServers = (Get-DnsClientServerAddress -AddressFamily IPv4 | Where-Object { $_.ServerAddresses.Count -gt 0 }).ServerAddresses | Select-Object -Unique
Write-Info "Local IPv4 DNS: $($dnsServers -join ', ')"
$cnDns = $dnsServers | Where-Object { $_ -match '^(114\.114\.|223\.5\.|223\.6\.|119\.29\.|180\.76\.|111\.|112\.|183\.|202\.|218\.|221\.)' }
if ($cnDns) {
  Write-Warn "CN/ISP DNS detected on local adapters ($($cnDns -join ', ')). Ensure your proxy client runs in TUN + Fake-IP mode to prevent DNS leaks."
} else {
  Write-Pass "No obvious CN ISP DNS on local IPv4 adapters."
}

$chromePol = (Get-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Google\Chrome" -Name "WebRtcIPHandlingPolicy" -ErrorAction SilentlyContinue).WebRtcIPHandlingPolicy
$edgePol   = (Get-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Edge" -Name "WebRtcIPHandlingPolicy" -ErrorAction SilentlyContinue).WebRtcIPHandlingPolicy
if ($chromePol -eq "disable_non_proxied_udp" -or $edgePol -eq "disable_non_proxied_udp") {
  Write-Pass "Browser policy WebRtcIPHandlingPolicy=disable_non_proxied_udp is enforced."
} else {
  Write-Warn "No system WebRTC policy found. Install 'WebRTC Protect' in Chrome/Edge (set Disable non-proxied UDP) or enable TUN mode."
}

Write-Host ""
Write-Host "=== [5/5] Claude Telemetry (OTLP 4317/4318 & Datadog) & Local Cache ===" -ForegroundColor White
$otlpVars = @("CLAUDE_CODE_ENABLE_TELEMETRY", "OTEL_EXPORTER_OTLP_ENDPOINT", "OTEL_EXPORTER_OTLP_METRICS_ENDPOINT", "OTEL_EXPORTER_OTLP_LOGS_ENDPOINT")
$foundOtlp = $false
foreach ($v in $otlpVars) {
  $val = [Environment]::GetEnvironmentVariable($v)
  if ($val) {
    Write-Warn "Env var set: $v=$val (OTLP telemetry often uses TCP 4317/4318)"
    $foundOtlp = $true
  }
}
if (-not $foundOtlp) { Write-Pass "No OTLP telemetry environment variables detected." }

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
  Write-Pass "Locked CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1 in $settingsPath"

  if ($ResetAuth) {
    $running = Get-Process -Name "Claude" -ErrorAction SilentlyContinue
    if ($running) {
      Write-Warn "Claude.exe is still running! Quit from system tray and end Claude.exe in Task Manager first, otherwise locked cache files cannot be moved."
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
        Write-Pass "Stripped cached account/device IDs from $claudeJson"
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
        Write-Pass "Moved Claude Desktop cache out of $dp"
      } catch {
        Write-Fail "Failed to move $dp (close Claude.exe completely and retry)."
      }
    }
    Write-Pass "Backup saved at: $bakDir"
    Write-Info "Browser step: also clear Site Data & Cookies for claude.ai, anthropic.com, and clau.de before signing in."
  }
} else {
  if (Test-Path $settingsPath) {
    $rawS = Get-Content -Raw $settingsPath
    if ($rawS -match 'CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC') {
      Write-Pass "Claude non-essential telemetry is disabled in $settingsPath"
    } else {
      Write-Warn "CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC not set in $settingsPath (run with -Clean to inject)."
    }
  } else {
    Write-Info "No $settingsPath found yet (run with -Clean to create telemetry lock)."
  }
  if ((Test-Path $claudeJson) -or ($foundDesktopPaths.Count -gt 0)) {
    Write-Info "Local Claude login/desktop cache detected ($($foundDesktopPaths -join '; ')). When switching from a banned account, run: -Clean -ResetAuth"
  }
}

Write-Host ""
Write-Host "  Maintained by CatEacc | TG: https://t.me/CatCryptoMaster" -ForegroundColor Cyan
