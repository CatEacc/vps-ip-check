<div align="center">

<a href="docker/claude-sandbox/README.md"><img src="cta_guide.svg" alt="vps-ip-check · 拒绝玄学假打分 · Claude 双容器零泄露沙箱" width="100%" /></a>

<br />

[![Release](https://img.shields.io/github/v/release/CatEacc/vps-ip-check?style=flat-square&color=10b981&label=Release)](https://github.com/CatEacc/vps-ip-check/releases)
[![Stars](https://img.shields.io/github/stars/CatEacc/vps-ip-check?style=flat-square&color=06b6d4&label=Stars)](https://github.com/CatEacc/vps-ip-check/stargazers)
[![Docker Sandbox](https://img.shields.io/badge/Claude_Sandbox-Zero_Leak-3b82f6?style=flat-square)](docker/claude-sandbox/README.md)
[![CI Check](https://img.shields.io/github/actions/workflow/status/CatEacc/vps-ip-check/ci.yml?style=flat-square&label=CI)](https://github.com/CatEacc/vps-ip-check/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-f59e0b?style=flat-square)](LICENSE)
[![Telegram](https://img.shields.io/badge/Telegram-%E7%8C%ABe%2Facc-26A5E4?style=flat-square&logo=telegram&logoColor=white)](https://t.me/CatCryptoMaster)
[![原生家宽咨询](https://img.shields.io/badge/%E5%8E%9F%E7%94%9F%E5%AE%B6%E5%AE%BD%E5%92%A8%E8%AF%A2-%40yuanshenSHBot-10b981?style=flat-square&logo=telegram&logoColor=white)](https://t.me/yuanshenSHBot)
[![RepoAlerts](https://repoalerts.com/badge/CatEacc/vps-ip-check.svg)](https://repoalerts.com/CatEacc/vps-ip-check?ref=badge)

<p>
  <b>中文</b> ·
  <a href="README_EN.md"><b>English</b></a> ·
  <a href="docker/claude-sandbox/README.md"><b>Claude 零泄露沙箱保姆教程</b></a> ·
  <a href="CLIENT_GUIDE.md"><b>四端订阅与防漏分流教程</b></a> ·
  <a href="#第-2-步一键导入-4-端-ai-防漏规则免手敲"><b>4 端规则直链</b></a> ·
  <a href="#claude-被封后换新号防关联实操步骤"><b>换号防关联</b></a> ·
  <a href="https://cateacc.github.io/"><b>总门户</b></a>
</p>

</div>

<p align="center">
  <strong>拒绝玄学假打分 · 6 库客观验 IP · 4 端防漏规则 · Docker 物理断网锁沙箱</strong>
</p>

**专治「明明买了干净美国节点或家宽，用 Claude / ChatGPT / Gemini / TikTok 还是莫名封号或降智」的隐形漏流工具箱**——支持 **Windows / macOS / Linux / VPS**，100% 明文源码可审计。

<p align="center">
  <img src="demo_ip_check.gif" alt="vps-ip-check 交互菜单与 6 库客观验 IP 实机演示" width="90%" />
</p>

---

## 配好之后你有什么

- **一眼看穿 IP 真实成色**：拒绝国内小站“0~100 纯净度假打分”，直接拉取 **IPinfo + IP2Location + RIR RDAP + ip-api + ipapi.is + DoH PTR** 原始字段与海外平台可达性，是真家宽还是机房广播一眼辨清。
- **抓出平时看不见的本机与中转漏洞**：Windows 6 步深度体检，一键揪出光猫偷偷分发的国内 IPv6（`240e` / `2408` / `2409`）、本机国内开发镜像源（`npm`/`pip`/`uv`）、系统时区冲突、以及中转机 `3x-ui` / `Xray` / `sing-box` 漏流。
- **4 端防漏分流开箱即用**：内置全局屏蔽 `UDP 443`（QUIC）、封堵 WebRTC `STUN` 与 **280+ 条 AI 全家桶及风控遥测域**（`datadoghq.com` / `statsig.com` / `sentry.io`），复制一条链接直接导入客户端。
- **物理级断网锁（Docker 双容器零泄露沙箱）**：内置最新版 `Xray-core`，支持直接粘贴 `vless://` 节点实现 **100% 纯全局走海外**；哪怕外面代理软件崩溃或切节点，容器内立刻物理断网，半个字节都不漏。

---

## 三步配稳你的防封环境

### 第 1 步：先跑一行命令做全套体检

#### Windows（PowerShell）

```powershell
# 1. 仅体检（6 库验 IP + 查国内 IPv6 前缀 / 开发镜像源 / 时区 / WebRTC，不改任何文件）
irm https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.ps1 | iex

# 2. 换号前按需关闭非必要遥测并备份清理旧号缓存
$s = irm https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.ps1
& ([scriptblock]::Create($s)) -Clean -ResetAuth
```

<p align="center">
  <img src="check_ps1_v120_real.png" alt="Windows PowerShell 真机运行 check.ps1 v1.2.0 六步防漏体检实拍" width="85%" />
</p>

#### Linux / macOS / VPS

```bash
# 打开交互菜单（验 IP / 审中转漏流 / 清 Claude 缓存 / 生成规则一屏直达）
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh)
```

<details>
<summary><b>Linux / macOS 常用直达参数（跳过菜单一步到位）</b></summary>

```bash
# 1. 客观检测当前出口 IP 原始字段（6 大数据库 + PTR + AI 平台可达性）
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh) --ip

# 2. 挂指定 SOCKS5 / HTTP 代理测某条家宽落地出口
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh) --ip --proxy socks5h://user:pass@host:port

# 3. 审计本机 3x-ui / Xray / sing-box 中转配置是否存在漏流隐患
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh) --relay

# 4. 审计 OTLP (4317/4318) 遥测，按需关闭 Claude Code 非必要上报
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh) --clean

# 5. 换号前自动备份并清理旧号本地凭证与桌面端缓存
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh) --clean --reset-auth

# 6. 在本机生成各端防漏规则与 Claude Code IP 漂移守卫脚本
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh) --gen
```

</details>

---

### 第 2 步：一键导入 4 端 AI 防漏规则（免手敲）

严守国内日常直连、海外 AI 与风控遥测全走代理，不误伤国内抖音：

| 客户端 | 怎么导入（完整图文见 [CLIENT_GUIDE.md](CLIENT_GUIDE.md)） | 开箱即用规则直链 |
| :--- | :--- | :--- |
| **v2rayN（Windows / Mac）** | 路由设置 -> 添加 -> **从订阅 Url 中导入规则**（解析策略选 `IPIfNonMatch`） | `https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/v2rayn_ai_antileak.json` |
| **v2rayNG（Android）** | 浏览器打开右侧链接全选复制 -> 路由设置 -> `⋮` -> **从剪贴板导入规则** | `https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/v2rayn_ai_antileak.json` |
| **Shadowrocket（小火箭）** | 配置 -> 右上角 `+` 粘贴下载 -> 点选「使用配置」-> 全局路由选「配置」 | `https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/shadowrocket_ai_antileak.conf` |
| **Clash / Mihomo** | 复制规则段合入配置，或看 [vps-clash-runbook](https://github.com/CatEacc/vps-clash-runbook) | `https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/mihomo_ai_antileak.yaml` |

---

### 第 3 步（重度 Claude Max / 多号隔离必看）：30 秒拉起双容器零泄露沙箱

如果你用顶配 Claude Max、跑多账号怕串号，或者担心代理软件崩溃重启那 1~2 秒把国内 IP 漏出去，直接用仓库内置的 **[`docker/claude-sandbox/`](docker/claude-sandbox/README.md)**：

- **傻瓜式零基础保姆教程**：从 **Docker 装到 D 盘不占 C 盘 -> 开 WSL/虚拟机开关 -> 装开源中文汉化包 -> 双击 `start.bat` 粘贴一条 `vless://` 节点 30 秒跑起**，每一步都写清楚了。
- **实机验证 0 泄露**：守门员容器内置最新版 `Xray-core` + `iptables OUTPUT policy DROP`，强行绕过代理直连直接超时掐死；连国内测速站也只显示你那一个美国节点 IP，外面真电脑照常刷抖音用微信互不干扰。

<p align="center">
  <a href="docker/claude-sandbox/README.md">
    <img src="docker/claude-sandbox/claude_sandbox_preview.png" alt="Claude 双容器零泄露沙箱真机实拍" width="82%" />
  </a>
</p>

<p align="center">
  <a href="docker/claude-sandbox/README.md"><strong>点击进入：Claude 双容器零泄露沙箱 · 一步步保姆教程</strong></a>
</p>

---

## Claude 被封后换新号防关联实操步骤

> 所有本地清理都会先自动备份到 `~/.claude_backup_*`，不会误删你的项目代码。

1. **彻底退出 Claude Desktop**：托盘右键 Quit，确认任务管理器或活动监视器里没有残留进程。
2. **一键备份并清理旧号缓存**：
   - Windows：跑上方 `check.ps1` 的 `-Clean -ResetAuth` 命令；
   - macOS / Linux：跑上方 `check.sh` 的 `--clean --reset-auth` 命令。
3. **清理浏览器站点数据**：手动删掉 `claude.ai`、`anthropic.com`、`clau.de` 的 Cookie 与本地存储（或直接改用上面的 Docker 隔离沙箱）。
4. **验完再登新号**：跑一次体检确认出口 IP、时区和防漏状态全绿，再登录新账号。

---

## 测出机房 IP 或懒得自己搭中转？原生双 ISP 家宽开箱即用

如果跑完上面的体检发现当前节点仍是机房/代理段，或者不想花时间自己挑干净落地 + 配 CN2 GIA 中转，也可以直接用作者自营的 **LooriHost 原生双 ISP 住宅家宽**：

- **可选落地**：美国 **ATT / Verizon**、台湾 **HiNet** 纯正双 ISP 原生家宽（拒绝广播段与万人骑机房）
- **中转与交付**：搭配 **DMIT CN2 GIA** 双线主备中转，晚高峰低丢包；支持小火箭 / Clash / v2rayN 一键导入，附赠全套 AI 防漏分流规则
- **套餐方式**：**合租 / 独享按需定制，私信客服看实测与报价**
- **联系入口**：私信客服 [**`@yuanshenSHBot`**](https://t.me/yuanshenSHBot) ｜ TG 频道 [**`@CatCryptoMaster`**](https://t.me/CatCryptoMaster) ｜ 交流群 [**`@loorigroup`**](https://t.me/loorigroup)

---

## CatEacc 开源运维全家桶

| 仓库 | 定位 |
| :--- | :--- |
| [CatEacc/vps-ip-check](https://github.com/CatEacc/vps-ip-check) | **本仓库** — 6 库客观验 IP、中转漏流审计、4 端防漏规则、Claude 双容器零泄露沙箱 |
| [CatEacc/vps-xray-runbook](https://github.com/CatEacc/vps-xray-runbook) | Xray-core & 3x-ui 一键部署（`setup.sh` 面板版 + `pure.sh` 无面板纯 JSON + 48 站非 CF SNI） |
| [CatEacc/vps-singbox-runbook](https://github.com/CatEacc/vps-singbox-runbook) | sing-box v1.14.8 零弃用极简部署（~20MB 单二进制，256M 小鸡首选） |
| [CatEacc/vps-clash-runbook](https://github.com/CatEacc/vps-clash-runbook) | Clash / Mihomo / 小火箭 / v2rayN 客户端保姆配置 |
| [CatEacc/vps-linux-tuning](https://github.com/CatEacc/vps-linux-tuning) | Linux 内核 BBR + FQ 分档调优、TCP 25 防封守卫、SSH 登录告警与 SNI 体检 |

## License

MIT License · 由 [猫e/acc (CatEacc)](https://github.com/CatEacc) 维护 · TG 频道：[https://t.me/CatCryptoMaster](https://t.me/CatCryptoMaster)
