<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/hero-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="docs/hero-light.svg">
  <img alt="vps-ip-check — 住宅家宽 6 库验真与四端 AI 防封规则总库" src="docs/hero-dark.svg" width="100%">
</picture>

[![Release](https://img.shields.io/github/v/release/CatEacc/vps-ip-check?style=flat-square&label=Release)](https://github.com/CatEacc/vps-ip-check/releases)
[![License](https://img.shields.io/github/license/CatEacc/vps-ip-check?style=flat-square)](LICENSE)
[![Platform](https://img.shields.io/badge/Platform-Windows%20%7C%20macOS%20%7C%20Linux-555?style=flat-square)](#纯新手-3-步防封自检不用懂技术)

# 介绍

一键验真你的节点 / 住宅家宽 IP 纯净度，顺带查出本机 IPv6、DNS、时区与中转漏流，并统一维护 **v2rayN / 小火箭（Shadowrocket）/ Mihomo / Clash 四端 AI 防封分流规则总库**（内置 Persona KYC 与反欺诈探针白名单、WebRTC STUN 拦截与 `#proxy` 零泄露 DoH）。

（需要 Chrome 独立隔离沙箱与 Docker 物理断网锁，请移步独立升级版仓库：[`CatEacc/ZeroLeak`](https://github.com/CatEacc/ZeroLeak)）

<details>
<summary><strong>懒人入口：复制提示词发给 AI Agent（Codex / Antigravity / Claude Code），一键帮你备份、接入四端规则并验收</strong></summary>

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

![vps-ip-check 6 步深度防漏体检与四端规则库](docs/ipcheck_preview.png)

# 纯新手 3 步防封自检（不用懂技术）

### 第 1 步：复制对应系统的一条命令，粘进终端回车

**Windows（打开 PowerShell 直接粘贴回车，纯只读 6 步体检）：**

```powershell
irm https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.ps1 | iex
```

**macOS / Linux / VPS（打开终端粘贴回车，交互菜单）：**

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh)
```

**不想跑脚本？零安装 AI 一键验货（复制发给 ChatGPT / Claude / Gemini / 任意联网 AI，详见 [AUDIT.md](AUDIT.md)）：**

```text
待检测 IP：<替换为你的出口 IP>

请完整阅读并严格按照以下客观审计标准执行核验：
https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/AUDIT.md

主动联网查询文中所列的权威商业情报库与公开路由数据，
交叉核对后输出中文版《IP 客观验货单》。
所有结论必须附带可点击复查的原始查询链接；
查不到的字段明确写“未查到”，严禁编造或引用国内野鸡纯净度网站打分。
```

> 还没买 VPS？自建机房推荐（含 AFF 官网同价）：[搬瓦工 BandwagonHost（优惠码 BWHCGLUKKB 立减 6.77%）](https://bandwagonhost.com/aff.php?aff=86554) · [DMIT 美西 / 亚太三网优化](https://www.dmit.io/aff.php?aff=27495)
>
> 需要原生双 ISP 家宽（美国 ATT / Verizon / 台湾 HiNet）或技术支持？联系 [@yuanshenSHBot](https://t.me/yuanshenSHBot)。

### 第 2 步：对照报告看清 3 件事（纯只读，不会改坏电脑）

- **IP 真假一眼看穿**：用 6 大数据库原始字段交叉核对，直接分辨真双 ISP 住宅家宽还是机房广播 IP，拒绝玄学假打分。
- **本机隐形漏流**：自动抓出光猫偷偷分配的国内 IPv6（`240e / 2408 / 2409`）、本机开发镜像源冲突、系统时区不匹配与 Claude 遥测。
- **中转机审计（VPS 端）**：在服务器上跑一次即可查出 3x-ui / Xray / sing-box 是否漏流或未禁用 IPv6。

### 第 3 步：给客户端导入对应的防漏分流规则

全部采用「国内正常直连 + AI 全家桶 / 人机验证 / Persona KYC / 支付强制走代理 + 漏网兜底走代理」白名单分流，内置 `UDP 443 (QUIC)` 与 `WebRTC STUN` 拦截，绝不拿国内 IP 试探海外高风控站：

| 客户端 / 用途 | 规则文件 | Raw 订阅直链 |
| :--- | :--- | :--- |
| **v2rayN / v2rayNG** | [v2rayn_ai_antileak.json](rules/v2rayn_ai_antileak.json) | [Raw 直链](https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/v2rayn_ai_antileak.json) |
| **Shadowrocket 完整防漏配置** | [shadowrocket_ai_antileak.conf](rules/shadowrocket_ai_antileak.conf) | [Raw 直链](https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/shadowrocket_ai_antileak.conf) |
| **Mihomo / FlClash / Clash Party** | [mihomo_ai_antileak.yaml](rules/mihomo_ai_antileak.yaml) | [Raw 直链](https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/mihomo_ai_antileak.yaml) |
| **AI + Persona KYC 独立规则集** | [ai-antileak.list](rules/ai-antileak.list) | [Raw 直链](https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/ai-antileak.list) |
| **WebRTC STUN 拦截规则集** | [webrtc-guard.list](rules/webrtc-guard.list) | [Raw 直链](https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/webrtc-guard.list) |

- **不会导入？** 直接照着 [四端防傻图文教程](docs/CLIENT_GUIDE.md) 或 [30 秒四端极速上手指南](https://cateacc.github.io/start.html) 点红框操作即可（iPhone 小火箭用户建议顺手关闭 Wi-Fi 详情里的「限制 IP 地址跟踪」）。

# 核心特点

- **6 库交叉验真**：直接读取多库原始 ASN / ISP / 代理与机房字段，配合 PTR 反向解析与 AI 平台连通性测试，10 秒看清 IP 真实底细。
- **专抓隐形封号元凶**：很多用户买了干净节点甚至真家宽依然被封 Claude / ChatGPT / TikTok，90% 是国内 IPv6、WebRTC、QUIC 绕行或时区/遥测穿帮，本脚本一次扫全。
- **Claude Code 换号与遥测清理**：支持一键关闭非必要遥测，换号前自动备份并清理旧号本地凭证缓存，避免连坐。
- **四端防漏规则开箱即用**：覆盖 v2rayN / v2rayNG / 小火箭 / Mihomo 全系列客户端，内置 280+ AI、验证码与支付关联域名防分裂。
- **100% 明文可审计**：纯 PowerShell / Shell 源码公开，默认体检模式全程只读、零系统改动。

# 文档与在线工具

- **AI 零安装一键验货提示词**：[AUDIT.md](AUDIT.md)（发给任意联网 AI，按 5 条客观硬标准生成中文 IP 验货单）
- **100 分网页版在线自检（免跑脚本）**：[https://cateacc.github.io/check.html](https://cateacc.github.io/check.html)
- **30 秒客户端上手指南**：[https://cateacc.github.io/start.html](https://cateacc.github.io/start.html)
- **四端防傻图文教程**：[docs/CLIENT_GUIDE.md](docs/CLIENT_GUIDE.md)
- **防封隔离沙箱 & 物理断网锁**：[CatEacc/ZeroLeak](https://github.com/CatEacc/ZeroLeak)
- **多语言与门户**：[English](docs/README_EN.md) · [开源总门户](https://cateacc.github.io/)

# 帮助

```text
常用直达参数 (check.sh):

  check.sh --ip                 6 库客观验当前出口 IP + PTR + AI 平台可达性
  check.sh --ip --proxy URL     挂指定 SOCKS5 / HTTP 代理测家宽落地出口
  check.sh --relay              审计本机 3x-ui / Xray / sing-box 中转漏流
  check.sh --clean              审计并关闭 Claude Code 非必要遥测
  check.sh --clean --reset-auth 换号前备份并清理旧号本地凭证缓存
  check.sh --gen                本机生成四端防漏规则与 IP 漂移守卫脚本

反馈问题: https://github.com/CatEacc/vps-ip-check/issues
频道 / 群: https://t.me/CatCryptoMaster · https://t.me/loorigroup
```
