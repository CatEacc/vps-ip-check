# vps-ip-check

面向 **Claude / OpenAI** 与 **Meta / TikTok** 等海外平台的住宅网络环境体检、中转 VPS 漏流审计与防泄漏规则生成工具。

**核心原则：不拿国内小站打分（IPPure / ping0 等）背书。** 海外平台风控只认原生网络属性、国外主流库与真实过盾表现，本工具全部基于海外一线真实信号做判断。

## 一键运行

### Linux / macOS / VPS（一键菜单）

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh)
```

常用直达参数：

```bash
# 1. 检测当前出口 IP 纯净度与海外平台真实过盾反应
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh) --ip

# 2. 通过指定代理测试某个落地 SOCKS5 / HTTP 出口
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh) --ip --proxy socks5h://user:pass@host:port

# 3. 审计本机 3x-ui / Xray / sing-box 中转配置是否存在漏中转 IP 隐患
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh) --relay

# 4. 一键生成 AI + Meta/TikTok 防泄漏客户端规则与 Claude Code IP 漂移守卫脚本
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.sh) --gen
```

### Windows（PowerShell 本机环境体检）

```powershell
irm https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.ps1 | iex
```

## 检测维度说明

1. **原生网络硬指标**
   - IPv4 / IPv6 出口检测（排查意外 IPv6 泄漏）
   - PTR 反向解析（识别原生家宽主机名 vs 机房/无 PTR 共享商宽池）
2. **国外主流风控数据库交叉核验**
   - `ipinfo.io`（地理位置、ASN、运营商、时区、Anycast）
   - `ipapi.is`（`is_datacenter`、`is_proxy`、`is_vpn`、`is_tor`、`is_abuser`、`asn.type`、`company.type`）
3. **海外一线平台真实过盾实测**
   - Cloudflare `cdn-cgi/trace` 落地地区与机房
   - `claude.ai`、`api.anthropic.com`、`chatgpt.com`、`facebook.com` 是否触发 Cloudflare Managed Challenge（`cf-mitigated` / `Just a moment...`）
   - Google 搜索是否触发 429 验证码或被重定向至 CN/HK（检测 IP 是否已被“送中”）
4. **中转 VPS 配置漏流审计（`--relay`）**
   - 扫描 `3x-ui` / `Xray` / `sing-box` 常见致命漏流坑：
     - `geosite:google -> direct` 截胡 `stun.l.google.com` 导致 WebRTC 泄漏中转机 IP
     - 入站未绑定落地出站、默认回落 `direct` 泄漏机房 IP
     - 入站关闭 `sniffing`
     - `domainStrategy` 误配 `IPIfNonMatch` 导致绕过 `geoip:private` / `geoip:cn`
     - 未拦截 `UDP 443`（QUIC）或出站 `TCP 25`（SMTP）
5. **分场景防泄漏模板（`--gen`）**
   - 生成 Mihomo / Bettbox / Clash Meta 与 Shadowrocket 防泄漏规则（禁 IPv6 + 拦 UDP 443 + 锁 `IP-ASN,32934` 等）
   - 生成 `claude-ip-guard.sh`（Claude Code 启动前出口 IP 漂移拦截脚本）

## 常见误区速查

- **看到本地真实 IP（WebRTC）或国内运营商 DNS 泄漏**：这 100% 是本地客户端未开 TUN 模式 / 未接管 DNS / 浏览器未禁 WebRTC，跟中转或落地 IP 无关。请开启客户端 **TUN + Fake-IP + 关闭 IPv6**，并在 Chrome/Edge 安装 **WebRTC Protect**（选 `Disable non-proxied UDP`）。
- **直连干净客户端仍弹 Cloudflare 盾、Google 429 或 Meta 定位飘回国内**：说明落地 IP 本身属于机房段或被污染的共享商宽池，换软路由或指纹浏览器都无法洗白，只能更换干净的独享原生住宅 IP。

## 关联项目

- [vps-xray-runbook](https://github.com/CatEacc/vps-xray-runbook) - 3x-ui / 纯净 Xray-core 自动化运维与中转落地脚本
- [vps-singbox-runbook](https://github.com/CatEacc/vps-singbox-runbook) - sing-box 多协议与家宽落地自动化脚本
- [vps-linux-tuning](https://github.com/CatEacc/vps-linux-tuning) - Linux VPS 网络内核与 BBR 调优脚本

## License

MIT
