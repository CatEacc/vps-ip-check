<div align="center">

<h1>vps-ip-check</h1>

[![Release](https://img.shields.io/github/v/release/CatEacc/vps-ip-check?style=flat-square&color=10b981&label=Release)](https://github.com/CatEacc/vps-ip-check/releases)
[![Stars](https://img.shields.io/github/stars/CatEacc/vps-ip-check?style=flat-square&color=06b6d4&label=Stars)](https://github.com/CatEacc/vps-ip-check/stargazers)
[![CI](https://github.com/CatEacc/vps-ip-check/actions/workflows/ci.yml/badge.svg)](https://github.com/CatEacc/vps-ip-check/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-f59e0b?style=flat-square)](LICENSE)
[![Telegram](https://img.shields.io/badge/Telegram-%E7%8C%ABe%2Facc-26A5E4?style=flat-square&logo=telegram&logoColor=white)](https://t.me/CatCryptoMaster)

<p>
  <a href="README_EN.md"><b>English</b></a> ·
  <a href="https://github.com/CatEacc/vps-xray-runbook">Xray 套件</a> ·
  <a href="https://github.com/CatEacc/vps-singbox-runbook">sing-box 套件</a> ·
  <a href="https://github.com/CatEacc/vps-clash-runbook">Clash 客户端</a> ·
  <a href="https://github.com/CatEacc/vps-linux-tuning">Linux 内核调优</a> ·
  <a href="https://t.me/CatCryptoMaster">TG 频道</a>
</p>

<img src="./ip_check_preview.png" alt="vps-ip-check 终端体检预览" width="760">

</div>

面向 **Claude / Claude Code / OpenAI** 与 **Meta / TikTok** 等场景的链路防泄漏体检、中转 VPS 审计、遥测/缓存净化与分流规则生成工具。

**设计原则：**
- 不采用国内小站“0~100 纯净度打分”（这类百分比分数多用于制造焦虑，海外主流库 MaxMind / IPinfo / IP2Location 并不存在该概念）；仅客观展示 **IPinfo + IP2Location + RIR RDAP + ip-api + ipapi.is + PTR** 原始字段与海外平台可达性；
- 不替任何 IP 背书“100% 防封”（海外真实账号同样存在风控与支付卡封号风险），专注于消除**可控的网络漏流、遥测分叉与本地旧号缓存关联**。

## 一键运行

### Linux / macOS / VPS（交互菜单）

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh)
```

常用直达参数：

```bash
# 1. 客观检测当前出口网络信息与海外平台可达性
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh) --ip

# 2. 通过指定代理测试某条落地 SOCKS5 / HTTP 出口
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh) --ip --proxy socks5h://user:pass@host:port

# 3. 审计本机 3x-ui / Xray / sing-box 中转配置是否存在漏流隐患
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh) --relay

# 4. 审计 OTLP (4317/4318) 遥测、关闭 Claude Code 非必要上报 (Datadog / Statsig)
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh) --clean

# 5. 换号前备份并清理被封旧号残留的本地凭证与缓存（~/.claude.json / statsig / Desktop 缓存）
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh) --clean --reset-auth

# 6. 生成防泄漏客户端规则（v2rayNG / Mihomo / Shadowrocket）与 Claude Code IP 漂移守卫
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh) --gen
```

### Windows（PowerShell 本机体检与净化）

```powershell
# 仅体检
irm https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.ps1 | iex

# 注入防遥测配置 / 换号清理旧缓存
$s = irm https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.ps1
& ([scriptblock]::Create($s)) -Clean
& ([scriptblock]::Create($s)) -Clean -ResetAuth
```

## 多端一键导入防漏规则（免手敲）

参考多源审计规则并严守字节跳动海内外隔离（不误伤国内抖音）：内置屏蔽 QUIC（UDP 443）、拦截 STUN 防 WebRTC 泄露、锁死 AI 全家桶与遥测域（Claude 含 `datadoghq.com`/`statsig.com`/`sentry.io`、ChatGPT、Gemini/Antigravity、Grok/xAI、Perplexity、Cursor、Copilot 等 + AI 直连 IP）、Google / Telegram（含官方 IP/ASN）/ X / Meta / TikTok & CapCut 海外 / 流媒体走代理、国内与公共 DNS 直连：

| 客户端 | 导入方式 | 一键订阅 / 规则 URL |
| :--- | :--- | :--- |
| **v2rayN（电脑）** | 路由设置 -> 添加 -> **从订阅 Url 中导入规则**（域名解析策略选 `IPIfNonMatch`） | `https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/v2rayn_ai_antileak.json` |
| **v2rayNG（安卓）** | 浏览器打开右侧链接全选复制 -> 路由设置 -> 右上角 `⋮` -> **从剪贴板导入规则**（域名解析策略选 `IPIfNonMatch`） | `https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/v2rayn_ai_antileak.json` |
| **Shadowrocket（小火箭）** | 配置 -> 右上角 `+` 粘贴 URL -> 选中启用 -> 全局路由选「配置」 | `https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/shadowrocket_ai_antileak.conf` |
| **Clash Verge Rev / Mihomo** | 复制规则段合入配置，或直接使用 [vps-clash-runbook](https://github.com/CatEacc/vps-clash-runbook) | `https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/mihomo_ai_antileak.yaml` |

## 核心解决的 4 类隐形坑

1. **Claude / Claude Code 旁路遥测与“未墙域名直连”问题**
   - `claude.ai` 本身未被 GFW 封锁，且 Claude Code 日志/遥测域名（如 `http-intake.logs.us5.datadoghq.com`、`statsig.anthropic.com`、`sentry.io`、`claudeusercontent.com`、`clau.de`）均不在传统 GFWList 中。一旦走直连就会形成“主请求在海外、遥测日志从国内直出”的双 IP 分裂。
   - **分场景按需选择**：使用正版订阅且代理分流已完整收住上述域名（`--gen` 已默认置顶锁死走同一出口）时，**保持默认即可**（可正常获取 GrowthBook 远程灰度特性与自动更新）；仅在**未做完整分流、接第三方中转 API 或有强隐私诉求**时，再按需运行 `--clean` 写入 `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1`（开启会同步停用远程灰度特性与自动更新，恢复默认需直接删除该字段而非设为 `0`）。同时自动检测是否误开 OTLP（TCP `4317` gRPC / `4318` HTTP）。
2. **被封号后本地残留身份缓存**
   - 切换新号与新 IP 前，若未清理 `~/.claude.json` 中的 `oauthAccount` / `userID`、`~/.claude/statsig` 及桌面端缓存（Windows `%APPDATA%\Claude` / macOS `~/Library/Application Support/Claude`），新号极易直接关联旧死号。`--clean --reset-auth` 会先完整备份旧文件，再安全抹除关联标识。
3. **中转 VPS 配置漏流审计（`--relay`）**
   - 自动扫描 `3x-ui` / `Xray` / `sing-box` 常见致命漏流：
     - `geosite:google -> direct` 截胡 `stun.l.google.com`，导致 WebRTC 暴露中转机真 IP
     - 入站未绑定落地出站，默认回落 `direct` 直出
     - 入站关闭 `sniffing`
     - `domainStrategy` 误配 `IPIfNonMatch` 绕过 `geoip:private` / `geoip:cn`
     - 未拦截 `UDP 443`（QUIC）或出站 `TCP 25`（SMTP）
4. **客户端防漏与规则生成（`--gen`）**
   - 生成 **`v2rayng_antileak_rules.json`**（基于 v2rayNG 官方最新规则合并，拆开 `domain` 与 `ip` 防 FakeDNS 失效，可直接剪贴板导入）、**`mihomo_antileak_rules.yaml`**、**`shadowrocket_antileak.conf`**（含 Meta `IP-ASN,32934` 与 TikTok 锁出口），以及 **`claude-ip-guard.sh`**（启动前 IP 漂移拦截）。

## 关联项目

- [vps-xray-runbook](https://github.com/CatEacc/vps-xray-runbook) - 3x-ui / 纯净 Xray-core 自动化运维与中转落地脚本
- [vps-singbox-runbook](https://github.com/CatEacc/vps-singbox-runbook) - sing-box 多协议与家宽落地自动化脚本
- [vps-linux-tuning](https://github.com/CatEacc/vps-linux-tuning) - Linux VPS 网络内核与 BBR 调优脚本

---

## 被封后换新号防关联 · 一步步实操教程

> 适用于账号被封后准备更换新账号与新 IP 出口前，先彻底切断旧号在本地电脑和链路上的残留关联（**所有本地操作都会先自动备份到 `~/.claude_backup_*`，不会直接误删个人项目代码**）。

### 第 1 步：彻底退出 Claude Desktop（必须先做）
如果桌面端还在后台运行，清理目录时要么报错文件被占用，要么退出瞬间把内存里的旧登录态重新写回磁盘。
- **Windows**：右键系统托盘 Claude 图标点 Quit，再打开任务管理器确认结束所有 `Claude.exe` 进程。
- **macOS**：顶部菜单栏点 `Claude -> Quit`（或 `Cmd + Q`），必要时在活动监视器确认进程已退出。

### 第 2 步：一键锁死遥测并备份清理全部本地与 Desktop 缓存

- **Windows（PowerShell）**——自动覆盖 `%APPDATA%\Claude`、微软商店 MSIX 路径 `%LOCALAPPDATA%\Packages\Claude_pzs8sxrjxfjjc\LocalCache\Roaming\Claude`、`%LOCALAPPDATA%\Claude`、`%LOCALAPPDATA%\AnthropicClaude` 以及 `%USERPROFILE%\.claude.json` / `.claude\statsig`：
  ```powershell
  $s = irm https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.ps1
  & ([scriptblock]::Create($s)) -Clean -ResetAuth
  ```
- **macOS / Linux（终端）**——自动覆盖 `~/Library/Application Support/Claude`、`~/Library/Caches/com.anthropic.claudefordesktop*`、`~/Library/Preferences/com.anthropic.claudefordesktop*.plist`、`~/.config/Claude` 以及 `~/.claude.json` / `~/.claude/statsig`：
  ```bash
  bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh) --clean --reset-auth
  ```

### 第 3 步：清理浏览器残留站点数据
脚本不会强改浏览器数据库。请在浏览器设置 -> 隐私与安全 -> 网站数据中，手动清除以下域名的 Cookie 与本地存储（建议新号单独建一个干净的浏览器 Profile）：
- `claude.ai`
- `anthropic.com`
- `clau.de`

### 第 4 步：加固代理链路后再登录新号
1. 本地代理客户端开启 **TUN 模式 + Fake-IP / 远程 DNS + 关闭 IPv6**；Chrome / Edge 安装 **WebRTC Protect** 并选 `Disable non-proxied UDP`。
2. 运行 `--gen` 生成防漏规则并导入客户端（或用中转机运行 `--relay` 确认无漏流），确保 `claude.ai`、`api.anthropic.com`、`http-intake.logs.us5.datadoghq.com`、`statsig.anthropic.com`、`sentry.io` 全部走同一条干净海外出口。
3. 再次运行 `check.sh --ip` 或 `check.ps1` 确认出口 IP、地区、Cloudflare / Claude 可达性全部正常后，再重新打开 Claude Desktop / Claude Code / 浏览器登录新账号。

## License

MIT License · 由 [猫e/acc (CatEacc)](https://github.com/CatEacc) 维护 · TG 频道：[https://t.me/CatCryptoMaster](https://t.me/CatCryptoMaster)
