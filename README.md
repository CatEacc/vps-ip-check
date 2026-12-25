<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/hero-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="docs/hero-light.svg">
  <img alt="vps-ip-check — 住宅家宽 6 库检测与 AI 防封分流规则" src="docs/hero-dark.svg" width="100%">
</picture>

[![Release](https://img.shields.io/github/v/release/CatEacc/vps-ip-check?style=flat-square&label=Release)](https://github.com/CatEacc/vps-ip-check/releases)
[![License](https://img.shields.io/github/license/CatEacc/vps-ip-check?style=flat-square)](LICENSE)
[![Platform](https://img.shields.io/badge/Platform-Windows%20%7C%20macOS%20%7C%20Linux-555?style=flat-square)](#纯新手-3-步自检不用懂技术)

# 介绍

一键查清你的节点 / 住宅家宽 IP 到底是不是真家宽，顺带排查本机 IPv6、DNS、时区和中转机泄露，并提供 **v2rayN / 小火箭（Shadowrocket）/ Clash（Mihomo / FlClash）三大客户端的 AI 防封分流规则**（内置 Persona KYC 白名单、WebRTC STUN 拦截和零泄露 DoH）。

（需要 Chrome 独立隔离沙箱和 Docker 物理断网锁，请移步升级版仓库：[`CatEacc/ZeroLeak`](https://github.com/CatEacc/ZeroLeak)）

<details>
<summary><strong>懒人入口：复制提示词发给 AI Agent（Codex / Antigravity / Claude Code），一键帮你备份、导入规则并验收</strong></summary>

```text
请读取 https://github.com/CatEacc/vps-ip-check 的规则目录（rules/），
帮我把本机代理客户端（Mihomo / FlClash / v2rayN / Shadowrocket）接入 AI 防封规则：
1. 先完整备份现有代理配置，保留原有节点订阅不变；
2. 写入 AI 防封规则（强制代理 OpenAI / Anthropic / Gemini / 遥测 / Stripe /
   Persona KYC 探针 fpcdn.io、fptls.com、fpjs.io、withpersona.com，
   拦截 UDP 443 QUIC 与 WebRTC STUN，关闭 IPv6）；
3. 重载客户端后，跑一遍 IP 出口、DNS 归属、IPv6 与时区一致性检测，
   输出验收结果和备份恢复路径。
```

</details>

# 纯新手 3 步自检（不用懂技术）

### 第 1 步：复制对应系统的一条命令，粘进终端回车

**Windows（打开 PowerShell 直接粘贴回车，纯只读 6 项检查）：**

```powershell
irm https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.ps1 | iex
```

**macOS / Linux / VPS（打开终端粘贴回车，交互菜单）：**

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh)
```

**不想跑脚本？零安装 AI 一键查 IP（复制发给 ChatGPT / Claude / Gemini / 任意联网 AI，详见 [AUDIT.md](AUDIT.md)）：**

```text
待检测 IP：<替换为你的出口 IP>

请完整阅读并严格按照以下客观审计标准执行核验：
https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/AUDIT.md

主动联网查询文中所列的权威商业情报库与公开路由数据，
交叉核对后输出中文版《IP 客观核验报告》。
所有结论必须附带可点击复查的原始查询链接；
查不到的字段明确写“未查到”，严禁编造或引用国内野鸡纯净度网站打分。
```

> 还没买 VPS？自建机房推荐（含 AFF 官网同价）：[搬瓦工 BandwagonHost（优惠码 BWHCGLUKKB 立减 6.77%）](https://bandwagonhost.com/aff.php?aff=86554) · [DMIT 美西 / 亚太三网优化](https://www.dmit.io/aff.php?aff=27495)
>
> 需要原生双 ISP 家宽（美国 ATT / Verizon / 台湾 HiNet）或技术支持？联系 [@yuanshenSHBot](https://t.me/yuanshenSHBot)。

### 第 2 步：对照报告看清 3 件事（纯只读，不会改坏电脑）

- **IP 真假一眼看穿**：用 6 大数据库原始字段交叉核对，直接分辨真双 ISP 住宅家宽还是机房广播 IP，不看玄学打分。
- **本机隐形泄露**：自动抓出光猫偷偷分配的国内 IPv6（`240e / 2408 / 2409`）、本机开发镜像源冲突、系统时区不匹配与 Claude 遥测。
- **中转机排查（VPS 端）**：在服务器上跑一次即可查出 3x-ui / Xray / sing-box 是否存在流量泄露或未关闭 IPv6。

### 第 3 步：直接复制对应客户端的 AI 防封分流规则

三份规则全部内置「国内正常直连 + AI 全家桶 / 人机验证 / Persona KYC / 支付强制走代理 + 兜底走代理」，同时拦截 `UDP 443 (QUIC)` 和 `WebRTC STUN`，点右上角即可直接复制导入：

**1. v2rayN / v2rayNG（[查看文件](rules/v2rayn_ai_antileak.json)）**

```text
https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/v2rayn_ai_antileak.json
```

**2. Shadowrocket 小火箭（[查看文件](rules/shadowrocket_ai_antileak.conf)）**

```text
https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/shadowrocket_ai_antileak.conf
```

**3. Clash / Mihomo / FlClash / Clash Party（[查看文件](rules/mihomo_ai_antileak.yaml)）**

```text
https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/mihomo_ai_antileak.yaml
```

- **不会导入？** 直接照着 [四端图文教程](docs/CLIENT_GUIDE.md) 或 [30 秒上手指南](https://cateacc.github.io/start.html) 点红框操作即可（iPhone 小火箭用户建议顺手关闭 Wi-Fi 详情里的「限制 IP 地址跟踪」）。

<details>
<summary>进阶用户：仅需单独引用 AI / WebRTC 规则集（Surge / 自定义小火箭配置）</summary>

- AI + Persona KYC 规则集：[ai-antileak.list](rules/ai-antileak.list)
- WebRTC STUN 拦截规则集：[webrtc-guard.list](rules/webrtc-guard.list)

</details>

# 核心特点

- **6 库交叉检测**：直接读取多库原始 ASN / ISP / 代理与机房字段，配合 PTR 反向解析与 AI 平台连通性测试，10 秒看清 IP 真实底细。
- **专抓隐形封号元凶**：很多人买了干净节点甚至真家宽依然被封 Claude / ChatGPT / TikTok，90% 是国内 IPv6、WebRTC、QUIC 绕行或时区/遥测穿帮，跑一遍脚本就能查全。
- **Claude Code 换号与遥测清理**：支持一键关闭非必要遥测，换号前自动备份并清理旧号本地凭证缓存，避免连坐。
- **三大客户端开箱即用**：覆盖 v2rayN / v2rayNG / 小火箭 / Clash（Mihomo）全系列，内置 280+ AI、验证码与支付关联域名防分裂。
- **100% 明文可审计**：纯 PowerShell / Shell 源码公开，默认体检模式全程只读、零系统改动。

# 文档与在线工具

- **AI 零安装查 IP 提示词**：[AUDIT.md](AUDIT.md)（发给任意联网 AI，按 5 条客观标准生成中文 IP 核验报告）
- **100 分网页版在线自检（免跑脚本）**：[https://cateacc.github.io/check.html](https://cateacc.github.io/check.html)
- **30 秒客户端上手指南**：[https://cateacc.github.io/start.html](https://cateacc.github.io/start.html)
- **四端图文教程**：[docs/CLIENT_GUIDE.md](docs/CLIENT_GUIDE.md)
- **防封隔离沙箱 & 物理断网锁**：[CatEacc/ZeroLeak](https://github.com/CatEacc/ZeroLeak)
- **多语言与门户**：[English](docs/README_EN.md) · [开源总门户](https://cateacc.github.io/)

# 帮助

```text
常用直达参数 (check.sh):

  check.sh --ip                 6 库检测当前出口 IP + PTR + AI 平台连通性
  check.sh --ip --proxy URL     挂指定 SOCKS5 / HTTP 代理测家宽落地出口
  check.sh --relay              检查本机 3x-ui / Xray / sing-box 中转泄露
  check.sh --clean              检查并关闭 Claude Code 非必要遥测
  check.sh --clean --reset-auth 换号前备份并清理旧号本地凭证缓存
  check.sh --gen                本机生成三大客户端防封规则与 IP 漂移守卫脚本

反馈问题: https://github.com/CatEacc/vps-ip-check/issues
频道 / 群: https://t.me/CatCryptoMaster · https://t.me/loorigroup
```
