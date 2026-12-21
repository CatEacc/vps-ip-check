# 介绍

最好用的住宅家宽 IP 纯净度检测 & 四端 AI 防漏分流规则库（Docker 物理断网锁已独立升级至 [`CatEacc/ZeroLeak`](https://github.com/CatEacc/ZeroLeak)）

![vps-ip-check 6 步深度防漏体检与四端规则库](docs/ipcheck_preview.png)

# 特点

- 快速体检 (10 秒出结果)
- 无敌好用
- 零学习成本
- 拒绝玄学假打分
- 6 大数据库原始字段交叉验 IP
- 一眼分辨双 ISP 真家宽与机房广播段
- 支持 Windows / macOS / Linux / VPS 全平台
- 一键抓出国内 IPv6 前缀 (240e/2408/2409) 泄露
- 一键抓出本机开发镜像源与系统时区冲突
- 一键审计中转机 3x-ui / Xray / sing-box 漏流
- 一键备份并清理旧号 Claude 缓存与遥测
- 一键生成 v2rayN / v2rayNG / 小火箭 / Clash 四端防漏规则
- 封堵 UDP 443 QUIC、WebRTC STUN 与 280+ 风控遥测域
- 内置 Docker 双容器物理断网锁沙箱 (iptables OUTPUT DROP)
- 100% 明文源码可审计
- 还有更多...

# 设计理念

设计理念为：**只看原始字段、抓全隐形漏流、物理级防穿帮**

很多人买了干净美国节点甚至真家宽，用 Claude / ChatGPT / TikTok 依然被封，90% 是因为光猫偷偷分了国内 IPv6、本地镜像源和时区冲突，或者代理重启瞬间回退直连。

本仓库从“客观验真 IP -> 抓本机与中转漏洞 -> 四端防漏规则 -> Docker 物理断网锁”一条龙兜底。

# 文档

门户与 100 分在线自检：https://cateacc.github.io/check.html · [30 秒四端极速上手指南](https://cateacc.github.io/start.html)

[四端防傻图文教程](docs/CLIENT_GUIDE.md) · [ZeroLeak 物理断网锁工作台](https://github.com/CatEacc/ZeroLeak) · [English](docs/README_EN.md)

原生双 ISP 家宽（美国 ATT / Verizon / 台湾 HiNet，合租/独享按需定制，私信看实测与报价）：https://t.me/yuanshenSHBot

# 安装

Windows (PowerShell) 一键 6 步体检（纯只读）：

```powershell
irm https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.ps1 | iex
```

Linux / macOS / VPS 交互菜单：

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh)
```

> 还没买 VPS？自建机房推荐（含 AFF 官网同价）：[搬瓦工 BandwagonHost（优惠码 `BWHCGLUKKB` 立减 6.77%）](https://bandwagonhost.com/aff.php?aff=86554) · [DMIT 美西 / 亚太三网优化](https://www.dmit.io/aff.php?aff=27495)

# 四端 AI 防漏分流规则

全部采用「国内域名/IP 直连 + 高风控 AI 强制代理 + 漏网兜底走代理」白名单机制（先封 UDP 443 QUIC、WebRTC STUN 与 280+ 风控遥测域，绝不拿国内 IP 试探直连海外站）：

- **v2rayN / v2rayNG**：[rules/v2rayn_ai_antileak.json](rules/v2rayn_ai_antileak.json)（直链：`https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/v2rayn_ai_antileak.json`）
- **Shadowrocket（小火箭）**：[rules/shadowrocket_ai_antileak.conf](rules/shadowrocket_ai_antileak.conf)（直链：`https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/shadowrocket_ai_antileak.conf`）
- **Clash / Mihomo / FlClash / Clash Party**：[rules/mihomo_ai_antileak.yaml](rules/mihomo_ai_antileak.yaml)（直链：`https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/mihomo_ai_antileak.yaml`）
- **四端详细导入步骤**：[docs/CLIENT_GUIDE.md](docs/CLIENT_GUIDE.md)

# 帮助

```text
常用直达参数:

  check.sh --ip                 6 库客观验当前出口 IP + PTR + AI 平台可达性
  check.sh --ip --proxy URL     挂指定 SOCKS5 / HTTP 代理测家宽落地出口
  check.sh --relay              审计本机 3x-ui / Xray / sing-box 中转漏流
  check.sh --clean              审计并关闭 Claude Code 非必要遥测
  check.sh --clean --reset-auth 换号前备份并清理旧号本地凭证缓存
  check.sh --gen                本机生成四端防漏规则与 IP 漂移守卫脚本

反馈问题: https://github.com/CatEacc/vps-ip-check/issues
频道 / 群: https://t.me/CatCryptoMaster · https://t.me/loorigroup
```
