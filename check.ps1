<#
.SYNOPSIS
  CatEacc vps-ip-check (Windows PowerShell)
.DESCRIPTION
  Chinese UI with high-contrast colors for Windows blue console,
  inline plain-Chinese notes, and an automatic summary conclusion.
#>

param(
  [string]$Proxy = "",
  [switch]$Clean = $false,
  [switch]$ResetAuth = $false
)

$ErrorActionPreference = "SilentlyContinue"
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}
if ($Proxy -match '^socks5://') { $Proxy = $Proxy -replace '^socks5://', 'socks5h://' }
$ua = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"
$hasEnvProxy = -not [string]::IsNullOrWhiteSpace("$($env:HTTP_PROXY)$($env:HTTPS_PROXY)$($env:ALL_PROXY)$($env:http_proxy)$($env:https_proxy)$($env:all_proxy)")
$inProxyMode = (-not [string]::IsNullOrWhiteSpace($Proxy)) -or $hasEnvProxy

function Show-CatEaccBanner {
  $e = [char]27
  $rs = "$e[0m"
  $bd = "$e[1m"
  $stops = @(
    @(103,232,249), @(56,189,248), @(59,130,246),
    @(244,63,94),   @(251,146,60), @(253,224,71)
  )
  $lines = @(
    '   ______      __  ______               ',
    '  / ____/___ _/ /_/ ____/___ ___________',
    ' / /   / __ `/ __/ __/ / __ `/ ___/ ___/',
    '/ /___/ /_/ / /_/ /___/ /_/ / /__/ /__  ',
    '\____/\__,_/\__/_____/\__,_/\___/\___/  '
  )
  Write-Host ""
  foreach ($line in $lines) {
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.Append("  $bd")
    for ($j = 0; $j -lt $line.Length; $j++) {
      $ch = $line[$j]
      if ($ch -eq ' ') { [void]$sb.Append(' '); continue }
      $t = [Math]::Min(1.0, $j / 41.0)
      $pos = $t * ($stops.Count - 1)
      $idx = [Math]::Min($stops.Count - 2, [int][Math]::Floor($pos))
      $f = $pos - $idx
      $r = [int][Math]::Round($stops[$idx][0] + ($stops[$idx+1][0] - $stops[$idx][0]) * $f)
      $g = [int][Math]::Round($stops[$idx][1] + ($stops[$idx+1][1] - $stops[$idx][1]) * $f)
      $b = [int][Math]::Round($stops[$idx][2] + ($stops[$idx+1][2] - $stops[$idx][2]) * $f)
      [void]$sb.Append("$e[38;2;$r;$g;${b}m$ch")
    }
    [void]$sb.Append($rs)
    Write-Host $sb.ToString()
  }
  $hr = "  $e[38;2;255;159;28m──────────────────────────────────────────────────────────$rs"
  Write-Host ""
  Write-Host "  $e[1;38;2;57;208;216m猫e/acc (CatEacc)$rs $e[38;2;220;228;238m· 网络防漏体检与 Claude 遥测/缓存净化工具$rs $e[1;38;2;245;197;66mv1.2.0$rs"
  Write-Host $hr
  Write-Host "  $e[38;2;121;192;255mGitHub:  $rs$e[38;2;88;166;255mhttps://github.com/CatEacc/vps-ip-check$rs"
  Write-Host "  $e[38;2;121;192;255mChannel: $rs$e[38;2;88;166;255mhttps://t.me/CatCryptoMaster$rs"
  Write-Host $hr
}

function Write-Pass($tag, $m) {
  Write-Host -NoNewline "  [通过] " -ForegroundColor Green
  Write-Host -NoNewline "$tag " -ForegroundColor White
  Write-Host "$m" -ForegroundColor Gray
}
function Write-Warn($tag, $m) {
  Write-Host -NoNewline "  [注意] " -ForegroundColor Yellow
  Write-Host -NoNewline "$tag " -ForegroundColor White
  Write-Host "$m" -ForegroundColor Yellow
}
function Write-Fail($tag, $m) {
  Write-Host -NoNewline "  [异常] " -ForegroundColor Red
  Write-Host -NoNewline "$tag " -ForegroundColor White
  Write-Host "$m" -ForegroundColor Red
}
function Write-Info($tag, $m) {
  Write-Host -NoNewline "  [信息] " -ForegroundColor Cyan
  Write-Host -NoNewline "$tag " -ForegroundColor White
  Write-Host "$m" -ForegroundColor Gray
}
function Write-Hr() {
  $e = [char]27
  Write-Host "  $e[38;2;255;159;28m──────────────────────────────────────────────────────────$e[0m"
}

function Format-CurlConfigValue([string]$Val) {
  if ($null -eq $Val) { return "" }
  $clean = ($Val -replace "[\r\n]", "")
  return $clean.Replace('\', '\\').Replace('"', '\"')
}

function Test-ValidIPv4([string]$IpStr) {
  if ([string]::IsNullOrWhiteSpace($IpStr)) { return $false }
  if ($IpStr -notmatch '^(\d{1,3}\.){3}\d{1,3}$') { return $false }
  $parsed = $null
  return ([System.Net.IPAddress]::TryParse($IpStr, [ref]$parsed) -and $parsed.AddressFamily -eq [System.Net.Sockets.AddressFamily]::InterNetwork)
}

function Test-ValidIPv6([string]$IpStr) {
  if ([string]::IsNullOrWhiteSpace($IpStr)) { return $false }
  if ($IpStr -notmatch ':' -or $IpStr -notmatch '^[0-9a-fA-F:.]+$') { return $false }
  $parsed = $null
  return ([System.Net.IPAddress]::TryParse($IpStr, [ref]$parsed) -and $parsed.AddressFamily -eq [System.Net.Sockets.AddressFamily]::InterNetworkV6)
}

function Invoke-CurlSafe([string[]]$CurlArgs, [string]$CfgUrl = "") {
  $useCfg = (-not [string]::IsNullOrWhiteSpace($Proxy)) -or (-not [string]::IsNullOrWhiteSpace($CfgUrl))
  $tmpCfg = $null
  try {
    if ($useCfg) {
      $tmpCfg = Join-Path $env:TEMP ("vic_curl_" + [Guid]::NewGuid().ToString("N") + ".cfg")
      $cfgLines = New-Object System.Collections.Generic.List[string]
      if (-not [string]::IsNullOrWhiteSpace($Proxy)) {
        $cfgLines.Add('noproxy = ""')
        $cfgLines.Add('proxy = "' + (Format-CurlConfigValue $Proxy) + '"')
      }
      if (-not [string]::IsNullOrWhiteSpace($CfgUrl)) {
        $cfgLines.Add('url = "' + (Format-CurlConfigValue $CfgUrl) + '"')
      }
      [System.IO.File]::WriteAllText($tmpCfg, ($cfgLines -join "`n") + "`n", (New-Object System.Text.UTF8Encoding($false)))
    }
    if ($Proxy) {
      $hadUpper = Test-Path Env:NO_PROXY
      $hadLower = Test-Path Env:no_proxy
      $origUpper = $env:NO_PROXY
      $origLower = $env:no_proxy
      try {
        Remove-Item Env:NO_PROXY,Env:no_proxy -ErrorAction SilentlyContinue
        $fullArgs = @("-q") + $CurlArgs + @("-K", $tmpCfg)
        return (& curl.exe @fullArgs 2>$null)
      } finally {
        if ($hadUpper) { $env:NO_PROXY = $origUpper } else { Remove-Item Env:NO_PROXY -ErrorAction SilentlyContinue }
        if ($hadLower) { $env:no_proxy = $origLower } else { Remove-Item Env:no_proxy -ErrorAction SilentlyContinue }
      }
    }
    if ($useCfg) {
      $fullArgs = $CurlArgs + @("-K", $tmpCfg)
      return (& curl.exe @fullArgs 2>$null)
    }
    return (& curl.exe @CurlArgs 2>$null)
  } finally {
    if ($tmpCfg -and (Test-Path -LiteralPath $tmpCfg)) {
      Remove-Item -LiteralPath $tmpCfg -Force -ErrorAction SilentlyContinue
    }
  }
}

function Invoke-WebText($url, [switch]$UseV4, [switch]$UseV6, [switch]$FailOnHttpError) {
  $curlArgs = @("-sS", "--max-time", "10", "-A", $ua)
  if ($FailOnHttpError) { $curlArgs += "-f" }
  if (-not $inProxyMode) {
    if ($UseV4) { $curlArgs += "-4" }
    if ($UseV6) { $curlArgs += "-6" }
  }
  $curlArgs += $url
  return (Invoke-CurlSafe $curlArgs) -join "`n"
}

Show-CatEaccBanner

if (-not (Get-Command curl.exe -ErrorAction SilentlyContinue)) {
  Write-Fail "环境检测:" "未找到系统 curl.exe（请确认 Windows 10/11 系统目录在 PATH 中，或手动安装 curl）。"
  exit 1
}

if (-not $inProxyMode) {
  try {
    $regProxyEnable = (Get-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings" -Name "ProxyEnable" -ErrorAction SilentlyContinue).ProxyEnable
    if ($regProxyEnable -eq 1) {
      Write-Host ""
      Write-Info "系统代理提示:" "检测到已开启 Windows 系统代理（curl.exe 默认不走注册表系统代理；若未开 TUN 虚拟网卡，测系统代理端口请加 -Proxy 参数）"
    }
  } catch {}
}

# Summary state trackers
$sumCountry = "未知"
$sumCountryCode = ""
$sumOrg = "未知"
$sumHosting = $null
$sumProxy = $null
$sumRdapType = ""
$sumIpv6Leak = $false
$sumCnDns = $false
$sumWebRtcPol = $false
$sumOtlp = $false
$sumTelemetryLocked = $false
$sumBlockedPlatforms = @()

Write-Host ""
Write-Host "  [1/6] 出口 IPv4 / IPv6 与 PTR 反向解析" -ForegroundColor Yellow
Write-Hr
$ipv4 = (Invoke-WebText "https://api.ipify.org" -UseV4 -FailOnHttpError).Trim()
if (-not (Test-ValidIPv4 $ipv4)) {
  $ipv4 = (Invoke-WebText "https://api4.ipify.org" -UseV4 -FailOnHttpError).Trim()
}
if (-not (Test-ValidIPv4 $ipv4)) {
  $ipv4 = (Invoke-WebText "https://ipv4.icanhazip.com" -UseV4 -FailOnHttpError).Trim()
}
if (-not (Test-ValidIPv4 $ipv4)) { $ipv4 = "" }

$ipv6 = (Invoke-WebText "https://api6.ipify.org" -UseV6 -FailOnHttpError).Trim()
if (-not (Test-ValidIPv6 $ipv6)) { $ipv6 = "" }

if (-not $ipv4) {
  Write-Fail "出站探测:" "无法获取合法的出站 IPv4 地址，请检查代理或 TUN 连接。"
  exit 1
}
Write-Info "出站 IPv4   :" "$ipv4 （当前对外公网 IP）"
if ($ipv6 -and ($ipv6 -ne $ipv4)) {
  $sumIpv6Leak = $true
  Write-Warn "出站 IPv6   :" "$ipv6 （开启了 IPv6 出口，如不需双栈建议在客户端关闭防泄漏）"
} elseif ($inProxyMode) {
  $directV6 = ""
  $savedProxyVars = @{}
  foreach ($pv in @("HTTP_PROXY","HTTPS_PROXY","ALL_PROXY","http_proxy","https_proxy","all_proxy","NO_PROXY","no_proxy")) {
    if (Test-Path "Env:$pv") { $savedProxyVars[$pv] = [Environment]::GetEnvironmentVariable($pv, "Process") }
    Remove-Item "Env:$pv" -ErrorAction SilentlyContinue
  }
  try {
    $directV6 = ((& curl.exe -q -f -sS -6 --noproxy "*" --max-time 3 "https://api6.ipify.org" 2>$null) -join "").Trim()
  } finally {
    foreach ($kv in $savedProxyVars.GetEnumerator()) {
      [Environment]::SetEnvironmentVariable($kv.Key, $kv.Value, "Process")
    }
  }
  if (Test-ValidIPv6 $directV6) {
    $sumIpv6Leak = $true
    Write-Warn "出站 IPv6   :" "代理节点本身无 IPv6，但本机存在可绕过系统代理直连的原生 IPv6 ($directV6)，未开全局 TUN 时建议关闭网卡 IPv6 防旁路泄漏"
  } else {
    Write-Pass "出站 IPv6   :" "未启用 / 无 IPv6 泄漏"
  }
} else {
  Write-Pass "出站 IPv6   :" "未启用 / 无 IPv6 泄漏"
}

function Get-PtrRecord($ip) {
  $parts = $ip.Split('.')
  if ($parts.Count -eq 4) {
    $rev = "$($parts[3]).$($parts[2]).$($parts[1]).$($parts[0]).in-addr.arpa"
    foreach ($doh in @(
      "https://dns.google/resolve?name=$rev&type=PTR",
      "https://cloudflare-dns.com/dns-query?name=$rev&type=PTR"
    )) {
      try {
        $dArgs = @("-sS", "--max-time", "6", "-H", "Accept: application/dns-json", $doh)
        $resp = ((Invoke-CurlSafe $dArgs) -join "`n") | ConvertFrom-Json
        if ($resp.Answer) {
          $ans = ($resp.Answer | Where-Object { $_.type -eq 12 } | Select-Object -First 1).data
          if ($ans) { return $ans.TrimEnd('.') }
        }
      } catch {}
    }
  }
  try {
    $h = [System.Net.Dns]::GetHostEntry($ip).HostName
    if ($h -and $h -ne $ip) { return $h.TrimEnd('.') }
  } catch {}
  return ""
}

$ptr = Get-PtrRecord $ipv4
$sumPtrRes = $false
if ($ptr) {
  if ($ptr -match '\.(res\.spectrum|sbcglobal|verizon|comcast|wavecable|frontiernet|cox|charter|att|optimum|sonic|lightspeed)\.') {
    $sumPtrRes = $true
    Write-Info "PTR 反向解析:" "$ptr （带运营商原生住宅/光纤域名解析特征）"
  } else {
    Write-Info "PTR 反向解析:" "$ptr （已配置反向域名）"
  }
} else {
  Write-Info "PTR 反向解析:" "无记录 （常见于机房、代理网关或部分未设 rDNS 的商宽池）"
}

Write-Host ""
Write-Host "  [2/6] 海外原生数据库交叉查询 (ipinfo + IP2Location + RDAP + ip-api + ipapi.is)" -ForegroundColor Yellow
Write-Hr
try {
  $infoArgs = @("-sS", "--max-time", "8", "-A", "CatEacc-IP-Check/1.1", "-H", "Accept: application/json", "https://ipinfo.io/$ipv4/json")
  $info = ((Invoke-CurlSafe $infoArgs) -join "`n") | ConvertFrom-Json
  if ($info.ip) {
    $sumCountryCode = "$($info.country)".Trim().ToUpper()
    $sumCountry = "$($info.country) $($info.city)"
    $sumOrg = "$($info.org)"
    Write-Info "ipinfo.io     :" "$($info.country), $($info.region), $($info.city) | $($info.org) | 时区=$($info.timezone)"
  } else {
    Write-Info "ipinfo.io     :" "暂不可用或触发匿名限流"
  }
} catch { Write-Info "ipinfo.io     :" "暂不可用或触发匿名限流" }

try {
  $l = Invoke-WebText "https://api.ip2location.io/?ip=$ipv4" | ConvertFrom-Json
  if ($l.ip) {
    if (-not $sumCountryCode -and $l.country_code) { $sumCountryCode = "$($l.country_code)".Trim().ToUpper() }
    if ($sumCountry -eq "未知") { $sumCountry = "$($l.country_code) $($l.city_name)" }
    if ($sumOrg -eq "未知") { $sumOrg = "AS$($l.asn) $($l.as)" }
    $pNote = if ($l.is_proxy) { "已标为代理" } else { "未被标为代理" }
    Write-Info "IP2Location   :" "$($l.country_code), $($l.region_name), $($l.city_name) | AS$($l.asn) ($($l.as)) | is_proxy=$($l.is_proxy)（$pNote）"
  }
} catch { Write-Info "IP2Location   :" "暂不可用或触发限流" }

try {
  $rdapArgs = @("-sSL", "--max-time", "10", "-A", "CatEacc-IP-Check/1.1", "-H", "Accept: application/rdap+json, application/json", "https://rdap.org/ip/$ipv4")
  $r = ((Invoke-CurlSafe $rdapArgs) -join "`n") | ConvertFrom-Json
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
    $sumRdapType = "$($r.type)"
    $tNote = if ($r.type -match 'ALLOCATION') { "运营商大网直分段" } elseif ($r.type -match 'ASSIGNMENT') { "细分子网/转租分配给下级机构" } else { "$($r.type)" }
    Write-Info "RIR 官方 RDAP :" "$($r.handle) ($($r.name)) | $($r.type)（$tNote）| 注册商=$regFn"
  }
} catch { Write-Info "RIR 官方 RDAP :" "暂不可用或触发限流" }

try {
  $c = Invoke-WebText "http://ip-api.com/json/${ipv4}?fields=status,country,countryCode,regionName,city,isp,org,as,hosting,proxy,mobile,query" | ConvertFrom-Json
  if ($c.status -eq "success") {
    $sumHosting = $c.hosting
    $sumProxy = $c.proxy
    if (-not $sumCountryCode -and $c.countryCode) { $sumCountryCode = "$($c.countryCode)".Trim().ToUpper() }
    if ($sumCountry -eq "未知") { $sumCountry = "$($c.countryCode) $($c.city)" }
    if ($sumOrg -eq "未知") { $sumOrg = "$($c.isp)" }
    $hNote = if ($c.hosting) { "机房/托管标签" } else { "非机房段" }
    $pNote2 = if ($c.proxy) { "代理标签" } else { "非公开代理" }
    $mNote = if ($c.mobile) { "移动蜂窝" } else { "非蜂窝" }
    Write-Info "ip-api.com    :" "$($c.countryCode), $($c.regionName), $($c.city) | ISP=$($c.isp) | $($c.as)"
    Write-Info "ip-api 标记   :" "hosting=$($c.hosting)（$hNote）, proxy=$($c.proxy)（$pNote2）, mobile=$($c.mobile)（$mNote）"
  }
} catch { Write-Info "ip-api.com    :" "暂不可用或触发限流" }

try {
  $cleanIpapiKey = if ($env:IPAPI_IS_KEY) { ($env:IPAPI_IS_KEY -replace '\s+', '') } else { "" }
  $hasIpapiKey = -not [string]::IsNullOrWhiteSpace($cleanIpapiKey)
  $ipapiUrl = if ($hasIpapiKey) { "https://api.ipapi.is/?q=$ipv4&key=$([Uri]::EscapeDataString($cleanIpapiKey))" } else { "https://api.ipapi.is/?q=$ipv4" }
  # 带 Key 或带 -Proxy 时统一通过 Invoke-CurlSafe 临时 -K 配置文件传入，既不在命令行暴露代理账密/API Key，又兼容 Windows 11 curl 8.13+
  $rawApi = if ($hasIpapiKey) {
    (Invoke-CurlSafe @("-sS", "--max-time", "10", "-A", $ua) -CfgUrl $ipapiUrl) -join "`n"
  } else {
    Invoke-WebText $ipapiUrl
  }
  $api = if ($rawApi) { $rawApi | ConvertFrom-Json } else { $null }
  if ($api.error) {
    Write-Info "ipapi.is      :" "查询失败 ($($api.error))"
  } elseif ($api.ip -eq $ipv4) {
    $asnStr = if ($api.asn -is [string]) { $api.asn } else { "AS$($api.asn.asn) ($($api.asn.org), type=$($api.asn.type))" }
    $compStr = if ($api.company -is [string]) { $api.company } else { "$($api.company.name) (type=$($api.company.type))" }
    $hasRisk = ($null -ne $api.is_datacenter) -or ($null -ne $api.is_proxy) -or ($null -ne $api.is_vpn) -or ($null -ne $api.is_abuser)
    $riskStr = if ($hasRisk) {
      " | dc=$($api.is_datacenter) proxy=$($api.is_proxy) vpn=$($api.is_vpn) abuser=$($api.is_abuser)"
    } elseif ($hasIpapiKey) {
      " (已带 Key 但未返回风控字段，请核对 Key 权限/额度)"
    } else {
      " (匿名精简版；设置 IPAPI_IS_KEY 可查风控字段)"
    }
    Write-Info "ipapi.is      :" "$asnStr | 所属公司=$compStr$riskStr"
  } else {
    Write-Info "ipapi.is      :" "未查到有效数据或触发限流"
  }
} catch { Write-Info "ipapi.is      :" "暂不可用或触发限流" }

Write-Host ""
Write-Host "  [3/6] 海外平台可达性与地区定位探测" -ForegroundColor Yellow
Write-Hr
$cfTrace = Invoke-WebText "https://www.cloudflare.com/cdn-cgi/trace"
$cfLoc = ($cfTrace -split "`n" | Where-Object { $_ -match '^loc=' }) -replace '^loc=', ''
$cfColo = ($cfTrace -split "`n" | Where-Object { $_ -match '^colo=' }) -replace '^colo=', ''
if ($cfLoc) {
  if ($cfLoc -in @("CN", "HK", "RU")) {
    $sumBlockedPlatforms += "Cloudflare($cfLoc)"
    Write-Fail "Cloudflare    :" "地区=$cfLoc | 节点=$cfColo （处于 Claude/OpenAI 受限地区）"
  } else {
    Write-Pass "Cloudflare    :" "地区=$cfLoc | 节点=$cfColo （出口地区正常可用）"
  }
}

function Probe-Url($label, $url, [bool]$AllowCurlCf = $false) {
  $tmpH = [System.IO.Path]::GetTempFileName()
  $tmpB = [System.IO.Path]::GetTempFileName()
  $args = @("-sS", "--max-time", "10", "-A", $ua, "-D", $tmpH, "-o", $tmpB, "-w", "%{http_code}", $url)
  $code = (Invoke-CurlSafe $args) -join ""
  $hdr = Get-Content -Raw $tmpH -ErrorAction SilentlyContinue
  $body = Get-Content -Raw $tmpB -ErrorAction SilentlyContinue
  Remove-Item $tmpH, $tmpB -Force -ErrorAction SilentlyContinue
  if (-not $code -or $code -eq "000") {
    $script:sumBlockedPlatforms += $label.Trim()
    Write-Fail "$label :" "连接超时或失败"
  } elseif ($code -eq "451" -or ($body -match 'App unavailable|unsupported_country|not available in your country')) {
    $script:sumBlockedPlatforms += $label.Trim()
    Write-Fail "$label :" "HTTP $code （当前出口地区受限）"
  } elseif (($hdr -match 'cf-mitigated:') -or ($body -match 'Just a moment\.\.\.')) {
    if ($AllowCurlCf) {
      Write-Info "$label :" "可达 (HTTP $code，curl 无浏览器指纹触发 CF JS 质询属正常现象)"
    } else {
      Write-Warn "$label :" "HTTP $code （触发 Cloudflare 托管质询，IP 复用度偏高）"
    }
  } elseif ($code -eq "429") {
    $script:sumBlockedPlatforms += "$($label.Trim())(429)"
    Write-Warn "$label :" "HTTP 429 （限流 / 共享高复用出口）"
  } elseif ($code -match '^5\d\d$') {
    $script:sumBlockedPlatforms += "$($label.Trim())($code)"
    Write-Fail "$label :" "HTTP $code （目标服务或出口返回 5xx 错误）"
  } elseif ($code -eq "403" -and -not $AllowCurlCf) {
    $script:sumBlockedPlatforms += "$($label.Trim())(403)"
    Write-Warn "$label :" "HTTP 403 （被拦截或拒绝访问）"
  } else {
    Write-Pass "$label :" "可达 (HTTP $code，接口正常响应无地区限制)"
  }
}

Probe-Url "Claude 网页  " "https://claude.ai/login" $true
Probe-Url "Claude API   " "https://api.anthropic.com/" $false
Probe-Url "OpenAI 网页  " "https://chatgpt.com/" $true
Probe-Url "Meta / FB    " "https://www.facebook.com/" $false

$gH = [System.IO.Path]::GetTempFileName()
$gArgs = @("-sS", "--max-time", "10", "-A", $ua, "-D", $gH, "-o", "NUL", "-w", "%{http_code}", "https://www.google.com/search?q=test")
$gCode = (Invoke-CurlSafe $gArgs) -join ""
$gHdr = Get-Content -Raw $gH -ErrorAction SilentlyContinue
Remove-Item $gH -Force -ErrorAction SilentlyContinue
$gLoc = ($gHdr -split "`n" | Where-Object { $_ -match '^location:' } | Select-Object -First 1)
if (-not $gCode -or $gCode -eq "000") {
  $sumBlockedPlatforms += "Google连接失败"
  Write-Fail "Google 搜索  :" "连接超时或失败"
} elseif ($gCode -eq "429" -or ($gLoc -match 'sorry/index')) {
  $sumBlockedPlatforms += "Google验证码/429"
  Write-Warn "Google 搜索  :" "触发验证码 / 429 （高复用共享出口）"
} elseif ($gLoc -match 'google\.cn|google\.com\.hk') {
  $sumBlockedPlatforms += "Google定位漂移"
  Write-Fail "Google 搜索  :" "被重定向至 CN/HK （IP 定位疑似漂移）"
} elseif ($gCode -in @("200", "302")) {
  Write-Pass "Google 搜索  :" "HTTP $gCode （无验证码、无定位漂移）"
} else {
  $sumBlockedPlatforms += "Google(HTTP $gCode)"
  Write-Warn "Google 搜索  :" "HTTP $gCode"
}

Write-Host ""
Write-Host "  [4/6] Windows 本机防漏检查 (本地网卡 DNS / 浏览器 WebRTC 策略)" -ForegroundColor Yellow
Write-Hr
$dnsServers = (Get-DnsClientServerAddress -AddressFamily IPv4 | Where-Object { $_.ServerAddresses.Count -gt 0 }).ServerAddresses | Select-Object -Unique
Write-Info "本机 IPv4 DNS:" "$($dnsServers -join ', ')"
$cnDns = $dnsServers | Where-Object { $_ -match '^(114\.114\.|223\.5\.|223\.6\.|119\.29\.|180\.76\.|111\.|112\.|183\.|202\.|218\.|221\.)' }
if ($cnDns) {
  $sumCnDns = $true
  Write-Warn "DNS 泄漏风险 :" "网卡发现国内 DNS ($($cnDns -join ', '))，客户端必须开 TUN + Fake-IP"
} else {
  Write-Pass "DNS 安全检查 :" "本机 IPv4 网卡未发现明显国内运营商 DNS"
}

$chromePol = (Get-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Google\Chrome" -Name "WebRtcIPHandlingPolicy" -ErrorAction SilentlyContinue).WebRtcIPHandlingPolicy
$edgePol   = (Get-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Edge" -Name "WebRtcIPHandlingPolicy" -ErrorAction SilentlyContinue).WebRtcIPHandlingPolicy
$webrtcExtIds = @("bkmmlbllpjdpgcgdohbaghfaecnddhni", "fjkmabmdepjfammlpliljpnbhleegehm", "eiadekoaikejlgdbkbdfeijglgfdalml")
$hasExt = $false
foreach ($ud in @("$env:LOCALAPPDATA\Google\Chrome\User Data", "$env:LOCALAPPDATA\Microsoft\Edge\User Data")) {
  if (Test-Path $ud) {
    foreach ($eid in $webrtcExtIds) {
      if (Get-ChildItem -Path $ud -Recurse -Depth 3 -Directory -Filter $eid -ErrorAction SilentlyContinue | Select-Object -First 1) {
        $hasExt = $true; break
      }
    }
  }
  if ($hasExt) { break }
}
if ($chromePol -eq "disable_non_proxied_udp" -or $edgePol -eq "disable_non_proxied_udp") {
  $sumWebRtcPol = $true
  Write-Pass "WebRTC 防护  :" "系统注册表已强制禁用非代理 UDP"
} elseif ($hasExt) {
  $sumWebRtcPol = $true
  Write-Pass "WebRTC 防护  :" "已检测到 Chrome/Edge WebRTC 防漏扩展（确认已选 Disable non-proxied UDP）"
} else {
  Write-Warn "WebRTC 防护  :" "未检测到系统策略或扩展，建议 Chrome/Edge 装 WebRTC Protect 并选 Disable non-proxied UDP"
}

Write-Host ""
Write-Host "  [5/6] Claude 遥测审计 (OTLP 4317/4318 / Datadog) 与本地缓存" -ForegroundColor Yellow
Write-Hr
$otlpVars = @("CLAUDE_CODE_ENABLE_TELEMETRY", "OTEL_EXPORTER_OTLP_ENDPOINT", "OTEL_EXPORTER_OTLP_METRICS_ENDPOINT", "OTEL_EXPORTER_OTLP_LOGS_ENDPOINT", "OTEL_METRICS_EXPORTER", "OTEL_LOGS_EXPORTER")
$foundOtlp = $false
foreach ($v in $otlpVars) {
  $val = [Environment]::GetEnvironmentVariable($v)
  if ($val) {
    Write-Warn "OTLP 环境变量:" "$v=$val （可能向 4317/4318 远端发指标）"
    $foundOtlp = $true
  }
}
$sumOtlp = $foundOtlp
if (-not $foundOtlp) { Write-Pass "OTLP 环境变量:" "未检测到 OTLP 自定义遥测环境变量" }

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
  $settingsParseOk = $true
  if (Test-Path $settingsPath) {
    try {
      $rawJson = (Get-Content -Raw -Encoding UTF8 $settingsPath).TrimStart([char]0xFEFF)
      if ($rawJson -and $rawJson.Trim()) {
        $parsed = $rawJson | ConvertFrom-Json
        if (-not ($parsed -is [PSCustomObject])) {
          throw "settings.json 根节点不是 JSON 对象"
        }
        $cfg = $parsed
      }
    } catch {
      $settingsParseOk = $false
      Write-Fail "遥测开关状态 :" "现有 $settingsPath JSON 解析失败，已保留原文件未覆盖: $($_.Exception.Message)"
    }
  }
  if ($settingsParseOk) {
    $settingsChanged = $false
    if (-not ($cfg.PSObject.Properties.Name -contains "env") -or -not ($cfg.env -is [PSCustomObject])) {
      $cfg | Add-Member -NotePropertyName "env" -NotePropertyValue ([PSCustomObject]@{}) -Force
      $settingsChanged = $true
    }
    foreach ($k in @("CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC", "DISABLE_TELEMETRY", "DISABLE_ERROR_REPORTING")) {
      $curVal = if ($cfg.env.PSObject.Properties.Name -contains $k) { "$($cfg.env.$k)" } else { "" }
      if ($curVal -ne "1") {
        $cfg.env | Add-Member -NotePropertyName $k -NotePropertyValue "1" -Force
        $settingsChanged = $true
      }
    }
    if ($cfg.env.PSObject.Properties.Name -contains "CLAUDE_CODE_ENABLE_TELEMETRY") {
      $cfg.env.PSObject.Properties.Remove("CLAUDE_CODE_ENABLE_TELEMETRY")
      $settingsChanged = $true
    }
    if ($settingsChanged -or -not (Test-Path $settingsPath)) {
      if (Test-Path $settingsPath) {
        $bakTs = Get-Date -Format "yyyyMMdd_HHmmss"
        Copy-Item -LiteralPath $settingsPath -Destination "${settingsPath}.bak.${bakTs}" -Force
      }
      Write-Utf8NoBom $settingsPath (($cfg | ConvertTo-Json -Depth 100) + "`n")
      Write-Pass "遥测开关状态 :" "已按需写入 CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1 -> $settingsPath"
    } else {
      Write-Pass "遥测开关状态 :" "Claude 非必要上报此前已配置关闭 -> $settingsPath"
    }
    $sumTelemetryLocked = $true
    Write-Info "副作用提醒   :" "已同步关闭 GrowthBook 远程灰度特性与自动更新；如需恢复默认，请直接删除该字段（勿设为 0）"
  }

  if ($ResetAuth) {
    $running = Get-Process -Name "Claude" -ErrorAction SilentlyContinue
    if ($running) {
      Write-Warn "进程冲突提示 :" "Claude.exe 仍在运行！请先彻底结束进程再重试。"
    }
    $ts = Get-Date -Format "yyyyMMdd_HHmmss"
    $randSuffix = [Guid]::NewGuid().ToString("N").Substring(0, 6)
    $bakDir = Join-Path $env:USERPROFILE ".claude_backup_${ts}_${randSuffix}"
    New-Item -ItemType Directory -Path $bakDir -ErrorAction Stop | Out-Null
    if (Test-Path $claudeJson) {
      Copy-Item $claudeJson (Join-Path $bakDir "dot_claude.json") -ErrorAction Stop
      try {
        $rawCj = (Get-Content -Raw -Encoding UTF8 $claudeJson).TrimStart([char]0xFEFF)
        $cj = $rawCj | ConvertFrom-Json
        foreach ($k in @("oauthAccount", "userID", "anonymousId", "cachedStatsigGates", "cachedGrowthBookFeatures")) {
          if ($cj.PSObject.Properties.Name -contains $k) {
            $cj.PSObject.Properties.Remove($k)
          }
        }
        Write-Utf8NoBom $claudeJson (($cj | ConvertTo-Json -Depth 10) + "`n")
        Write-Pass "CLI 身份清理 :" "已剥离旧账号/设备标识 -> $claudeJson"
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
        Write-Pass "桌面缓存清理 :" "已移出 -> $dp"
      } catch {
        Write-Fail "桌面缓存清理 :" "移动 $dp 失败（请先彻底结束 Claude.exe）"
      }
    }
    Write-Pass "旧环境备份   :" "已保存在 $bakDir"
    Write-Info "浏览器提醒   :" "重登新号前请手动清掉 claude.ai、anthropic.com、clau.de 站点数据"
  }
} else {
  if (Test-Path $settingsPath) {
    $rawS = Get-Content -Raw -Encoding UTF8 $settingsPath
    if ($rawS -match '"CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC"\s*:\s*"?1"?') {
      $sumTelemetryLocked = $true
      Write-Pass "遥测开关状态 :" "已在 settings.json 中关闭非必要上报（同步停用远程灰度特性与自动更新）"
    } else {
      Write-Info "遥测开关状态 :" "保持默认（代理分流收住 datadog/statsig/sentry 即可；如需关闭可按需带 -Clean）"
    }
  } else {
    Write-Info "遥测开关状态 :" "尚无 settings.json（正版订阅+完整分流保持默认即可；未兜底分流/接中转可按需带 -Clean）"
  }
  if ((Test-Path $claudeJson) -or ($foundDesktopPaths.Count -gt 0)) {
    Write-Info "本地缓存状态 :" "检测到 Claude 登录/桌面缓存（换新号请使用 -Clean -ResetAuth）"
  }
}

Write-Host ""
Write-Host "  [6/6] Claude 桌面/CLI 深度环境防漏体检 (IPv6 前缀 / 国内镜像源 / 时区)" -ForegroundColor Cyan
Write-Hr

# 7.1 Local NIC China ISP IPv6 prefix scan (240e CT / 2408 CU / 2409 CMCC)
$sumCnIpv6Prefix = @()
try {
  $v6Addrs = Get-NetIPAddress -AddressFamily IPv6 -ErrorAction SilentlyContinue | Where-Object { $_.IPAddress -match '^(240e|2408|2409|240a|240c):' }
  foreach ($a in $v6Addrs) {
    $ispTag = if ($a.IPAddress -match '^240e:') { "电信" } elseif ($a.IPAddress -match '^2408:') { "联通" } elseif ($a.IPAddress -match '^2409:') { "移动" } else { "国内运营商" }
    $sumCnIpv6Prefix += "$($a.IPAddress) ($ispTag/$($a.InterfaceAlias))"
  }
} catch {}
if ($sumCnIpv6Prefix.Count -gt 0) {
  Write-Fail "网卡国内IPv6 :" "检测到光猫下发的国内 IPv6 前缀: $($sumCnIpv6Prefix -join '; ')"
  Write-Warn "一键封堵建议 :" "管理员 PowerShell 执行: Disable-NetAdapterBinding -Name '*' -ComponentID ms_tcpip6"
} else {
  Write-Pass "网卡国内IPv6 :" "未检测到 240e/2408/2409 国内运营商公网 IPv6 地址"
}

# 7.2 Dev package mirror scan (npm / pip / uv / git / env)
$mirrorPattern = 'npmmirror\.com|taobao\.org|tsinghua\.edu\.cn|aliyun\.com|tencent\.com|ustc\.edu\.cn|huaweicloud\.com|bfsu\.edu\.cn|mirrors\.163\.com|mirrors\.zju\.edu\.cn'
$sumCnMirrors = @()
$mirrorFiles = @(
  (Join-Path $env:USERPROFILE ".npmrc"),
  (Join-Path $env:APPDATA "pip\pip.ini"),
  (Join-Path $env:USERPROFILE "pip\pip.ini"),
  (Join-Path $env:APPDATA "uv\uv.toml"),
  (Join-Path $env:USERPROFILE ".config\uv\uv.toml"),
  (Join-Path $env:USERPROFILE ".gitconfig"),
  (Join-Path $env:USERPROFILE ".cargo\config.toml")
)
foreach ($mf in $mirrorFiles) {
  if (Test-Path $mf) {
    try {
      $content = Get-Content -Raw -Encoding UTF8 $mf -ErrorAction SilentlyContinue
      if ($content -match $mirrorPattern) {
        $sumCnMirrors += (Split-Path -Leaf $mf)
      }
    } catch {}
  }
}
foreach ($ev in @('NPM_CONFIG_REGISTRY', 'PIP_INDEX_URL', 'UV_DEFAULT_INDEX', 'ELECTRON_MIRROR', 'RUSTUP_DIST_SERVER')) {
  $val = [Environment]::GetEnvironmentVariable($ev)
  if ($val -and ($val -match $mirrorPattern)) {
    $sumCnMirrors += "ENV:$ev"
  }
}
if ($sumCnMirrors.Count -gt 0) {
  Write-Warn "国内开发镜像 :" "检测到国内镜像源配置: $($sumCnMirrors -join ', ')（跑 Claude Code CLI 建议改回官方源或使用 Docker 沙箱）"
} else {
  Write-Pass "国内开发镜像 :" "未检测到 npm / pip / uv / git / cargo 国内镜像源残留"
}

# 7.3 System timezone vs exit IP country check
$sumTzMismatch = $false
$localTz = [TimeZoneInfo]::Local.Id
$localUtcOff = [TimeZoneInfo]::Local.GetUtcOffset([DateTime]::UtcNow).TotalHours
$utc8Regions = @('CN', 'HK', 'MO', 'TW', 'SG', 'MY', 'PH')
if ($sumCountryCode -and ($sumCountryCode -notin $utc8Regions) -and ($localUtcOff -eq 8)) {
  $sumTzMismatch = $true
  Write-Warn "系统时区比对 :" "本机时区为 $localTz (UTC+8)，与出口国家 ($sumCountry) 不一致（网页版可用无痕/改时区，重度 Claude Max 推荐 CatEacc/ZeroLeak）"
} else {
  Write-Pass "系统时区比对 :" "本机时区 $localTz 与出口 ($sumCountry) 无明显冲突"
}

Write-Host ""
Write-Host "  === 综合体检结论 ===" -ForegroundColor Yellow
Write-Hr
if ($sumBlockedPlatforms.Count -eq 0) {
  Write-Pass "1. 出口与平台:" "当前出口 $ipv4 ($sumCountry | $sumOrg)，Claude / OpenAI / Meta / Google / CF 全部可达无地区封锁。"
} else {
  Write-Fail "1. 出口与平台:" "当前出口 $ipv4 ($sumCountry)，部分受限/失败: $($sumBlockedPlatforms -join ', ')"
}
$ptrNote = if ($sumPtrRes) { "且带运营商原生住宅/光纤 PTR ($ptr)，" } elseif ($ptr) { "PTR=$ptr，" } else { "" }
$ipDesc = if ($sumHosting -eq $true -and $sumProxy -eq $false) {
  "库归属 $sumOrg ($sumRdapType)，${ptrNote}无 proxy 代理标记；ip-api 标有 hosting=true（属商业/托管段标记，能正常过平台即可用，严谨养号/社媒建议用纯住宅段）。"
} elseif ($sumHosting -eq $false -and $sumProxy -eq $false) {
  "库归属 $sumOrg ($sumRdapType)，${ptrNote}非机房也非代理段（原生干净住宅成色）。"
} else {
  "库归属 $sumOrg ($sumRdapType)，${ptrNote}hosting=$sumHosting, proxy=$sumProxy。"
}
Write-Info "2. IP 画像解读:" $ipDesc

$leakList = @()
if ($sumIpv6Leak) { $leakList += "存在 IPv6 出口（若跑纯 IPv4 规则请关闭）" }
if ($sumCnIpv6Prefix.Count -gt 0) { $leakList += "网卡存在国内运营商 IPv6 前缀" }
if ($sumCnDns) { $leakList += "网卡含国内 DNS（需确保已开 TUN+FakeIP）" }
if (-not $sumWebRtcPol) { $leakList += "WebRTC 未检测到系统策略或扩展" }
if ($sumCnMirrors.Count -gt 0) { $leakList += "检测到国内开发镜像源 ($($sumCnMirrors -join '/'))" }
if ($sumTzMismatch) { $leakList += "本机时区 ($localTz) 与出口 ($sumCountry) 不一致" }
if ($leakList.Count -eq 0) {
  Write-Pass "3. 本机防漏项:" "IPv6 / DNS / WebRTC 防护全部就绪。"
} else {
  Write-Warn "3. 本机防漏项:" ($leakList -join "；")
}

if ($sumOtlp) {
  Write-Warn "4. Claude 遥测:" "本机开有 OTLP 遥测环境变量，请确认是否为本人主动配置。"
} elseif ($sumTelemetryLocked) {
  Write-Pass "4. Claude 遥测:" "已按需关闭非必要后台上报（注意：远程灰度特性与自动更新已同步关闭）。"
} else {
  Write-Info "4. Claude 遥测:" "正版订阅且分流已收住 datadoghq.com / statsig.com / sentry.io 时保持默认即可；仅在未兜底分流、接第三方中转或强隐私需求时按需跑 -Clean。"
}

Write-Host ""
Write-Host "  本工具由 猫e/acc (CatEacc) 维护提供" -ForegroundColor Cyan
Write-Host -NoNewline "  TG 频道: " -ForegroundColor Yellow
Write-Host "https://t.me/CatCryptoMaster" -ForegroundColor Cyan
