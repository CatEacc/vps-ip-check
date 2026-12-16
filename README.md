<div align="center">

<h1>vps-ip-check</h1>

[![Release](https://img.shields.io/github/v/release/CatEacc/vps-ip-check?style=flat-square&color=10b981&label=Release)](https://github.com/CatEacc/vps-ip-check/releases)
[![Stars](https://img.shields.io/github/stars/CatEacc/vps-ip-check?style=flat-square&color=06b6d4&label=Stars)](https://github.com/CatEacc/vps-ip-check/stargazers)
[![CI](https://img.shields.io/github/actions/workflow/status/CatEacc/vps-ip-check/ci.yml?style=flat-square&label=CI)](https://github.com/CatEacc/vps-ip-check/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-f59e0b?style=flat-square)](LICENSE)
[![Telegram](https://img.shields.io/badge/Telegram-%E7%8C%ABe%2Facc-26A5E4?style=flat-square&logo=telegram&logoColor=white)](https://t.me/CatCryptoMaster)

<p>
  <b>中文</b> ·
  <a href="README_EN.md"><b>English</b></a> ·
  <a href="#一秒找对命令按场景对号入座"><b>快速上手</b></a> ·
  <a href="CLIENT_GUIDE.md"><b>四端导入与分流教程</b></a> ·
  <a href="#多端一键导入-ai-防漏规则免手敲"><b>4 端防漏规则直链</b></a> ·
  <a href="#claude-被封后换新号防关联实操步骤"><b>换号防关联教程</b></a> ·
  <a href="https://cateacc.github.io/"><b>CatEacc 总门户</b></a>
</p>

<p>
  <strong>拒绝玄学假打分 · 6 库客观验 IP · 查中转漏流 · Claude 换号清残留 · 4 端防漏规则一键导入</strong>
</p>

<img src="./demo_ip_check.gif" alt="vps-ip-check 交互菜单与 6 库客观验 IP 实机演示" width="90%">

</div>

专治 **Claude / Claude Code / ChatGPT / Gemini / Meta / TikTok** 场景下「明明买了干净节点/家宽，还是莫名封号或跳风控」的隐形漏流工具箱——支持 **Linux / macOS / Windows / VPS**，100% 明文可审计。

---

## 一秒找对命令（按场景对号入座）

| 你现在遇到的问题 | 直接做什么 |
| :--- | :--- |
| 想验家宽 / 落地 IP 真实属性（住宅还是机房、PTR、AI 可达性） | 跑 `check.sh --ip` 或 Windows `check.ps1` |
| 怀疑自己的 `3x-ui` / `Xray` / `sing-box` 中转机有漏流 | 在中转 VPS 上跑 `check.sh --relay` |
| **Claude 被封准备换新号**，怕旧号本地缓存 / 遥测关联新号 | 跑 `--clean --reset-auth`（自动先备份再清理） |
| 懒得自己配分流，直接要**防漏规则**（禁 QUIC + 封 STUN + 280+ AI/遥测域） | 直接复制下方 **4 端一键导入直链** |

---

## 一键运行

### Linux / macOS / VPS

```bash
# 打开交互菜单（全部功能一屏直达）
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh)
```

<details>
<summary><b>常用直达参数（跳过菜单一步到位）</b></summary>

```bash
# 1. 客观检测当前出口 IP 原始字段（6 大数据库 + PTR + AI 平台可达性）
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh) --ip

# 2. 挂指定 SOCKS5 / HTTP 代理测某条家宽落地出口
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh) --ip --proxy socks5h://user:pass@host:port

# 3. 审计本机 3x-ui / Xray / sing-box 中转配置是否存在漏流隐患
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh) --relay

# 4. 审计 OTLP (4317/4318) 遥测，按需关闭 Claude Code 非必要上报 (Datadog / Statsig)
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh) --clean

# 5. 换号前自动备份并清理旧号本地凭证与桌面端缓存（~/.claude.json / statsig / Desktop）
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh) --clean --reset-auth

# 6. 在本机生成各端防漏规则与 Claude Code IP 漂移守卫脚本
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh) --gen
```

</details>

### Windows（PowerShell）

```powershell
# 1. 仅体检（客观验 IP + 本地环境排查，不改动任何文件）
irm https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.ps1 | iex

# 2. 关闭非必要遥测 / Claude 被封换号前备份并清理旧号残留缓存
$s = irm https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.ps1
& ([scriptblock]::Create($s)) -Clean
& ([scriptblock]::Create($s)) -Clean -ResetAuth
```

---

## 多端一键导入 AI 防漏规则（免手敲）

内置 **全局屏蔽 UDP 443（QUIC）**、**拦截 WebRTC STUN**、**280+ 条 AI 全家桶与遥测风控域**（Claude 含 `datadoghq.com`/`statsig.com`/`sentry.io`、OpenAI/ChatGPT、Gemini/Antigravity、Grok、Perplexity、Cursor、Copilot 等），并严守字节跳动海内外隔离（不误伤国内抖音）：

| 客户端 | 怎么导入 | 开箱即用规则直链 |
| :--- | :--- | :--- |
| **v2rayN（电脑）** | 路由设置 -> 添加 -> **从订阅 Url 中导入规则**（域名解析策略选 `IPIfNonMatch`） | `https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/v2rayn_ai_antileak.json` |
| **v2rayNG（安卓）** | 浏览器打开右侧链接全选复制 -> 路由设置 -> 右上角 `⋮` -> **从剪贴板导入规则**（解析策略选 `IPIfNonMatch`） | `https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/v2rayn_ai_antileak.json` |
| **Shadowrocket（小火箭）** | 配置 -> 右上角 `+` 粘贴 URL -> 选中启用 -> 全局路由选「配置」 | `https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/shadowrocket_ai_antileak.conf` |
| **Clash Verge Rev / Mihomo / FlClash** | 复制规则段合入配置，或直接看 [vps-clash-runbook](https://github.com/CatEacc/vps-clash-runbook) | `https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/mihomo_ai_antileak.yaml` |

---

## 进阶选装：Claude 双容器零泄露隔离沙箱（Docker Kill Switch）

> 适合 **重度 Claude Max / 多号隔离** 用户：如果担心电脑休眠唤醒或代理软件闪退重启那 1~3 秒把国内真 IP / DNS / IPv6 漏出去，可以直接跑本仓库内置的 **[`docker/claude-sandbox/`](docker/claude-sandbox/README.md)**（内含零基础保姆教程：Docker 装 D 盘 + WSL 开启 + 开源中文汉化包 + 30 秒一键启动）：
> - **`proxy-gate`（守门员容器）**：内置最新版 `Xray-core`，支持**直接粘贴 `vless://` 节点链接 100% 纯全局走海外**（彻底脱离本机客户端的国内直连分流），也支持接本机代理端口；启动即激活 `iptables -P OUTPUT DROP` 物理断网锁，除节点出口外一切直连全部掐死；
> - **`claude-box`（隔离密室）**：`network_mode: "service:proxy-gate"` 无独立网卡、彻底禁 IPv6、锁死美国时区与纯英文环境，本机浏览器打开 `http://127.0.0.1:3000` 即可直接使用（Windows 双击 `start.bat` / Mac 执行 `./start.sh`）。

![Claude 双容器零泄露沙箱真机实拍](docker/claude-sandbox/claude_sandbox_preview.png)

---

## 为什么明明挂了代理还是会被封？（本工具专治 4 类隐形坑）

1. **Claude / Claude Code 旁路遥测与“未墙域名直连”**
   - `claude.ai` 及 Claude Code 的遥测域（`http-intake.logs.us5.datadoghq.com`、`statsig.anthropic.com`、`sentry.io`、`claudeusercontent.com`、`clau.de`）不在传统 GFWList 中。一旦漏走直连，就会形成「主对话在海外、后台日志从国内直出」的双 IP 分裂。
   - **按需处理**：正版订阅且上述域名已全部锁进同一代理出口时保持默认即可；若未做完整分流或接第三方中转，可用 `--clean` 写入 `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1`（同时自动排查是否误开 OTLP `4317`/`4318` 端口）。
2. **被封旧号的本地残留缓存直接关联新号**
   - 换新号与新 IP 前，如果没清掉 `~/.claude.json`（`oauthAccount` / `userID`）、`~/.claude/statsig` 以及 Claude Desktop 缓存，新号一登就会串到旧死号。`--clean --reset-auth` 会**先完整备份到 `~/.claude_backup_*`**，再安全清理关联标识。
3. **中转 VPS 配置隐形漏流（`--relay`）**
   - 一键扫描 `3x-ui` / `Xray` / `sing-box` 常见致命漏流：`geosite:google -> direct` 误放 `stun.l.google.com` 暴露中转机 IP、入站未绑定落地出站回落 `direct`、关闭 `sniffing`、`domainStrategy` 误配绕过 `geoip:cn`、未拦 `UDP 443` 或出站 `TCP 25`。
4. **拒绝国内小站“0～100 纯净度假打分”**
   - 海外主流库（MaxMind / IPinfo / IP2Location）根本没有“纯净度百分比”概念。本工具直接输出 **IPinfo + IP2Location + RIR RDAP + ip-api + ipapi.is + DoH PTR** 原始字段与海外平台真实可达性，不制造焦虑，也不吹“100% 防封”，只帮你把可控的链路漏流与本地关联全部清干净。

---

## Claude 被封后换新号防关联实操步骤

> 所有本地清理都会先自动备份到 `~/.claude_backup_*`，不会误删你的项目代码。

1. **彻底退出 Claude Desktop**：
   - Windows：托盘右键 `Quit`，任务管理器确认没有残留 `Claude.exe`。
   - macOS：顶部菜单 `Claude -> Quit`（`Cmd + Q`），活动监视器确认完全退出。
2. **一键锁死遥测并备份清理旧号缓存**：
   - **Windows（PowerShell）**：覆盖 `%APPDATA%\Claude`、微软商店 MSIX 路径、`%LOCALAPPDATA%\Claude`、`%USERPROFILE%\.claude.json` 及 `.claude\statsig`：
     ```powershell
     $s = irm https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.ps1
     & ([scriptblock]::Create($s)) -Clean -ResetAuth
     ```
   - **macOS / Linux**：覆盖 `~/Library/Application Support/Claude`、`Caches/Preferences`、`~/.config/Claude`、`~/.claude.json` 及 `.claude/statsig`：
     ```bash
     bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh) --clean --reset-auth
     ```
3. **清理浏览器站点数据**：在浏览器设置中手动清除 `claude.ai`、`anthropic.com`、`clau.de` 的 Cookie 与本地存储（建议给新号单开一个干净的浏览器 Profile）。
4. **加固代理链路后再登录新号**：
   - 客户端开启 **TUN 模式 + Fake-IP / 远程 DNS + 关闭 IPv6**，导入上方对应客户端的防漏规则；
   - 再次运行 `check.sh --ip` 或 `check.ps1` 确认出口 IP、地区与平台可达性无误后，再登录新账号。

---

## CatEacc 开源运维全家桶

| 仓库 | 定位 |
| :--- | :--- |
| [CatEacc/vps-ip-check](https://github.com/CatEacc/vps-ip-check) | **本仓库** — 6 库客观验 IP、中转漏流审计、Claude 换号清残留、4 端防漏规则 |
| [CatEacc/vps-xray-runbook](https://github.com/CatEacc/vps-xray-runbook) | Xray-core & 3x-ui 一键部署（`setup.sh` 面板版 + `pure.sh` 无面板纯 JSON + 48 站非 CF SNI） |
| [CatEacc/vps-singbox-runbook](https://github.com/CatEacc/vps-singbox-runbook) | sing-box v1.14.8 零弃用极简部署（~20MB 单二进制，256M 小鸡首选） |
| [CatEacc/vps-clash-runbook](https://github.com/CatEacc/vps-clash-runbook) | Clash Verge Rev / Mihomo / FlClash / 小火箭 / v2rayN 客户端保姆配置 |
| [CatEacc/vps-linux-tuning](https://github.com/CatEacc/vps-linux-tuning) | Linux 内核 BBR + FQ 分档调优、TCP 25 防封守卫、SSH 登录告警与 SNI 体检 |

## License

MIT License · 由 [猫e/acc (CatEacc)](https://github.com/CatEacc) 维护 · TG 频道：[https://t.me/CatCryptoMaster](https://t.me/CatCryptoMaster)

