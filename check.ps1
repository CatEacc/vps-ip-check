<#
.SYNOPSIS
  vps-ip-check (Windows PowerShell) - Local Client Leak & Western-Standard Exit IP Audit
.DESCRIPTION
  Checks:
    1. Outbound IPv4 / IPv6 leak & PTR reverse DNS
    2. Western databases (ipinfo.io + ipapi.is)
    3. Overseas platform probes (Cloudflare trace & challenge, Claude, OpenAI, Google, Meta)
    4. Windows local leak hygiene (active IPv6 adapters, CN DNS servers, Chrome/Edge WebRTC policy)
.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\check.ps1
  powershell -ExecutionPolicy Bypass -File .\check.ps1 -Proxy "http://127.0.0.1:7890"
#>

param(
  [string]$Proxy = ""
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
Write-Host "=== [1/4] Exit IP & IPv6 Leak Check ===" -ForegroundColor White
$ipv4 = (Invoke-WebText "https://api.ipify.org" -UseV4).Trim()
$ipv6 = (Invoke-WebText "https://api64.ipify.org" -UseV6).Trim()

if (-not $ipv4) {
  Write-Fail "Failed to detect outbound IPv4. Check your proxy/TUN connection."
  exit 1
}
Write-Info "Outbound IPv4 : $ipv4"
if ($ipv6 -and ($ipv6 -ne $ipv4)) {
  Write-Warn "Outbound IPv6 : $ipv6 (IPv6 active; disable IPv6 on client to avoid leaks on Meta/Claude)"
} else {
  Write-Pass "Outbound IPv6 : None / Disabled"
}

try {
  $ptr = [System.Net.Dns]::GetHostEntry($ipv4).HostName
  if ($ptr -and $ptr -ne $ipv4) {
    Write-Info "PTR (rDNS)    : $ptr"
    if ($ptr -match '\.(res\.spectrum|sbcglobal|verizon|comcast|wavecable|frontiernet|cox|charter|att|optimum|sonic)\.') {
      Write-Pass "PTR matches native residential ISP hostname."
    } elseif ($ptr -match 'amazonaws|googleusercontent|digitalocean|vultr|linode|hetzner|ovh|racknerd|colocrossing|hosting|vps|cloud') {
      Write-Fail "PTR indicates datacenter / hosting IP."
    } else {
      Write-Warn "PTR present ($ptr); verify whether it is residential."
    }
  } else {
    Write-Warn "PTR (rDNS)    : Empty (common on datacenter or shared proxy pools)"
  }
} catch {
  Write-Warn "PTR (rDNS)    : Empty"
}

Write-Host ""
Write-Host "=== [2/4] Western Databases (ipinfo.io + ip-api.com + ipapi.is) ===" -ForegroundColor White
try {
  $info = Invoke-WebText "https://ipinfo.io/$ipv4/json" | ConvertFrom-Json
  if ($info.ip) {
    Write-Info "ipinfo.io     : $($info.country), $($info.region), $($info.city) | $($info.org) | TZ=$($info.timezone)"
  }
} catch { Write-Warn "ipinfo.io query failed." }

try {
  $c = Invoke-WebText "http://ip-api.com/json/${ipv4}?fields=status,country,countryCode,regionName,city,isp,org,as,hosting,proxy,mobile,query" | ConvertFrom-Json
  if ($c.status -eq "success") {
    Write-Info "ip-api.com    : $($c.countryCode), $($c.regionName), $($c.city) | ISP=$($c.isp) | $($c.as)"
    if ($c.hosting -or $c.proxy) {
      Write-Fail "ip-api.com    : Flagged (hosting=$($c.hosting), proxy=$($c.proxy))"
    } else {
      Write-Pass "ip-api.com    : Residential / Non-hosting (hosting=false, proxy=false)"
    }
  }
} catch { Write-Warn "ip-api.com query failed." }

try {
  $api = Invoke-WebText "https://api.ipapi.is/?q=$ipv4" | ConvertFrom-Json
  if ($api.ip) {
    $asnStr = if ($api.asn -is [string]) { $api.asn } else { "AS$($api.asn.asn) ($($api.asn.org))" }
    $compStr = if ($api.company -is [string]) { $api.company } else { "$($api.company.name)" }
    Write-Info "ipapi.is      : $asnStr | Company=$compStr"
    $flags = @()
    if ($api.is_datacenter -eq $true) { $flags += "DATACENTER" }
    if ($api.is_proxy -eq $true)      { $flags += "PROXY" }
    if ($api.is_vpn -eq $true)        { $flags += "VPN" }
    if ($api.is_tor -eq $true)        { $flags += "TOR" }
    if ($api.is_abuser -eq $true)     { $flags += "ABUSER" }
    if ($flags.Count -gt 0) {
      Write-Fail "ipapi.is Risk : Flagged as $($flags -join ', ')"
    }
  }
} catch { Write-Warn "ipapi.is query failed." }

Write-Host ""
Write-Host "=== [3/4] Overseas Platform & Region Reachability Probe ===" -ForegroundColor White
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
    Write-Fail "$label : HTTP 429 (rate-limited / abused shared IP)"
  } else {
    Write-Pass "$label : Reachable (HTTP $code, no region block)"
  }
}

Probe-Url "Claude Web   " "https://claude.ai/login" $true
Probe-Url "Claude API   " "https://api.anthropic.com/" $false
Probe-Url "OpenAI Web   " "https://chatgpt.com/" $true
Probe-Url "Meta / FB    " "https://www.facebook.com/" $false

Write-Host ""
Write-Host "=== [4/4] Windows Local Leak Hygiene (DNS / IPv6 / WebRTC Policy) ===" -ForegroundColor White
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
