# CatEacc 真假家宽与 IP 客观验货指南 (AI Agent Prompt)

> 零安装、零配置：将本文件 Raw 链接与待测 IP 一起发给任意支持联网的 AI（ChatGPT / Claude / Gemini / Perplexity / 各类 AI Agent），即可自动交叉核验权威数据库并输出客观中文验货单，拒绝野鸡“纯净度评分”。

## 一键使用提示词

```text
待检测 IP：<替换为你的出口 IP>

请完整阅读并严格按照以下客观审计标准执行核验：
https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/AUDIT.md

主动联网查询文中所列的权威商业情报库与公开路由数据，交叉核对后输出中文版《IP 客观验货单》。
所有结论必须附带可点击复查的原始查询链接；查不到的字段明确写“未查到”，严禁编造或引用国内野鸡纯净度网站打分。
```

---

## 审计铁律（AI 必须遵守）

1. **禁止采信非权威“纯净度分数”**：海外平台（Anthropic / OpenAI / Google / Cloudflare / Stripe）实际采购的是 **MaxMind / IPinfo / IP2Location / BGP RPKI**，绝不采信任何自创“IP 纯净度百分制”的第三方中文导流站。
2. **禁止编造**：若某个接口限流或无法访问，如实标注 `无法获取`，不得猜测字段值。
3. **区分“真终端家宽”与“骨干网/广播段”**：
   - `NTT (AS2914)`、`Cogent (AS174)`、`GTT (AS3257)`、`Arelion (AS1299)` 属于国际一级骨干网批发商，**不是住宅宽带运营商**。
   - 若 `ASN` 显示为 ISP，但 `Company / Organization` 实际为 Hosting/VPS 商家，属于“租壳/广播段”，不得判定为真原生住宅家宽。

---

## 5 项核心核验维度与权威数据源

### 1. ASN 与主体归属（判断是不是终端宽带运营商）
- 查询源：
  - `https://ipinfo.io/<IP>/json`（或网页 `https://ipinfo.io/<IP>`）
  - `https://bgp.tools/prefix/<IP>`
- 核对要点：
  - 真实终端家宽常见 ASN：AT&T (`AS7018`)、Verizon (`AS701`)、CenturyLink/Lumen (`AS209`)、Comcast (`AS7922`)、Spectrum (`AS20115`)、HiNet (`AS3462`) 等。
  - **ASN 历史遗留命名避坑**：部分传统大运营商因历史并购沿用带 `Business` 的 ASN 注册名（最典型为 **Verizon `AS701` 注册名历史沿用 `Verizon Business`**，实为早期收购 UUNET 遗留，其名下同时承载海量 Verizon Fios 住宅宽带与小微静态宽带），**严禁仅凭组织名含 `Business` 字样直接否定其原生宽带属性或将其降级为机房**。
  - **双 ISP 核验**：优先核对 **IP2Location**（`Usage Type` 与 `AS Usage Type` 是否同时为 `ISP` / `Fixed Line ISP`）并结合 **IPinfo / ARIN / BGP** 确认无第三方托管商（Hosting/VPS）挂靠；若用户提供了 `ipapi.is` API Key，也可同步核对 `asn.type` 与 `company.type` 是否同为 `isp`。

### 2. 商业风控库交叉核验（代理 / 机房 / VPN 标记）
- 主查询源（零 Key 可直接核验）：
  - `https://www.ip2location.com/demo/<IP>`（核对 `Usage Type` 与 `AS Usage Type` 是否为 `ISP` / `Fixed Line ISP` / `ISP/MOB`，以及 `Anonymous Proxy` 是否为 `No`）
  - `https://ipinfo.io/<IP>`（核对网页 Privacy 栏：`VPN` / `Proxy` / `Tor` / `Relay` / `Hosting` / `Residential Proxy` 是否均为未检测到）
- 可选补充源：
  - `https://api.ipapi.is/?q=<IP>`（**注意**：`ipapi.is` 官方已收紧匿名接口权限，无 API Key 时仅返回归属地、ASN 名称、公司名称与 PTR，不再返回 `is_datacenter` / `is_proxy` / `is_vpn` / `is_abuser` / `asn.type` / `company.type`；零配置审计时仅作基础归属与 PTR 辅证，**不因匿名接口缺这些字段而扣分或标 WARN**。若用户自备免费 API Key 可补充完整风控字段）
- 判定规则：任一权威库明确标为 `Hosting / Data Center / DCH / Proxy / VPN`，即不可宣称为纯净真家宽。

### 3. PTR 反向解析（rDNS 原生特征）
- 查询源：DNS PTR 查询（如 `https://dns.google/resolve?name=<reversed-ip>.in-addr.arpa&type=PTR` 或 `bgp.tools`）。
- 核对要点：
  - 原生住宅宽带通常具备标准运营商域名规律（如 `*.sbcglobal.net`、`*.fios.verizon.net`、`*.qwest.net`、`*.dynamic-ip.hinet.net`）。
  - **原厂静态宽带（Static ISP）客观判定**：长期托管场景下的真宽带常使用运营商原厂静态 IP 池（例如 PTR 明确带 `static-*.fios.verizon.net`、AT&T 固定块、HiNet 固定制）。判定时须将「ISP 归属」与「是否静态分配」分开：仅当 PTR 或运营商记录支持静态池特征、且权威风控库 `Usage Type` 标为 `ISP` 且无 `Hosting / DCH / Proxy / VPN` 标记时，方可归类为**原厂静态宽带（Static ISP）**；缺乏静态分配证据时仅写“原生 ISP 宽带（静态性未核实）”，且不对任何第三方平台的风控结果做绝对保证。
  - 空 PTR 或含 `vps`、`cloud`、`host`、`server`、`static-dc` 字样通常为机房段。

### 4. 原生注册地与实际广播地一致性
- 查询源：ARIN / RIPE / APNIC WHOIS 与 `bgp.tools` / `ipinfo.io`。
- 核对要点：检查 IP 注册国家（RIR Country）与实际使用国家/城市是否一致，识别跨洲拉过去广播的“漂流 IP”。

### 5. 客观滥用记录与黑名单
- 查询源：
  - `https://scamalytics.com/ip/<IP>`（核对 Fraud Score 与 Proxy/VPN/Server 标记）
  - `https://www.abuseipdb.com/check/<IP>`（核对近 90 天举报次数与 Confidence of Abuse）

---

## 输出模板（AI 严格按此格式交付）

```markdown
# IP 客观验货单：<IP>

## 1. 一句话结论
- **真实类型**：[真原生双 ISP 住宅家宽 / 原厂静态宽带 (Static ISP) / 商业宽带 / 广播租壳段 / 机房 Hosting / 证据不足待核实]
- **适用场景建议**：[高风控 AI & 社媒主号 / 常规海外浏览 / 仅适合普通中转]

## 2. 五维核验明细
| 核验维度 | 实测结果 | 判定 | 原始复查链接 |
| :--- | :--- | :--- | :--- |
| ASN 与双主体 | ASxxxx / <运营商> (`Usage Type` / `AS Usage Type`；如有 Key 附 `asn.type`/`company.type`) | PASS / WARN / FAIL | [IPinfo](...) / [IP2Location](...) / [BGP.tools](...) |
| 商业风控库 | IP2Location + IPinfo Privacy 关键字段 | PASS / WARN / FAIL | [IP2Location](...) / [IPinfo](...) |
| PTR 反向解析 | `<PTR 记录或无>` | PASS / WARN | [DNS PTR](...) |
| 原生 / 广播 | RIR 注册地 vs 广播落地 | PASS / WARN | [BGP.tools](...) |
| 滥用与风控分 | Scamalytics 分数 / AbuseIPDB 举报数 | PASS / WARN / FAIL | [Scamalytics](...) / [AbuseIPDB](...) |

## 3. 风险提示与复查建议
- 列出具体扣分原因或异常字段；若存在查不到的项，如实说明。
```
