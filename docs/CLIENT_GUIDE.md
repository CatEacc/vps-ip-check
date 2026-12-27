# 四端客户端防傻教程（下载选包 + 订阅导入 + AI 防漏分流，逐屏红框实拍）

> 适用软件：**电脑 v2rayN（Win / Mac）**、**安卓 v2rayNG**、**iPhone / iPad 小火箭（Shadowrocket）**、**FlClash / Clash Party / Mihomo**。
> 配套防漏仓库：[CatEacc/vps-ip-check](https://github.com/CatEacc/vps-ip-check) · 100 分在线防漏自检：https://cateacc.github.io/check.html

---

## 开始前先看这 5 条防傻铁律（30 秒避开 99% 的坑）

1. **千万别下载聊天框里弹出的 `.json` 附件**：Telegram / 微信发你 `https://...` 订阅链接时，只**长按/右键复制蓝色网址本身**，不要点那个绿色下载图标把文件下到手机里。
2. **只从下方官方 GitHub / App Store 下载软件**：绝对不要去百度搜下载链接（全是假冒套壳和盗版木马）。
3. **日常永远选「规则模式 / 配置 / 绕过大陆」**：不要无脑开「全局模式（Global）」，全局会把淘宝、微信、抖音全部绕到海外变卡，还会疯狂浪费流量。
4. **v2rayN 导入防漏规则最容易漏的一步**：粘贴 `.json` 链接后，**必须先点窗口顶部第 4 个按钮「从订阅 Url 中导入规则」**，等下方刷出规则列表后再点「确定」保存（下文有 3 张红框图对照）。
5. **用 Claude / ChatGPT / TikTok 前先花 10 秒验一下**：在浏览器打开 [https://cateacc.github.io/check.html](https://cateacc.github.io/check.html)，确认出口 IP、Claude 地区、WebRTC 与时区全绿再登号。

---

## 一、Windows / macOS 电脑：`v2rayN`（最推荐，照红框点）

### 1. 下载正版（别下错包）
打开 [v2rayN 官方 Releases](https://github.com/2dust/v2rayN/releases) -> 展开底部 `Assets`：
- **Windows 电脑**：照下图红框选 **`v2rayN-windows-64.zip`**（或 `v2rayN-windows-64-With-Core.zip`，自带完整运行环境），下载后**完整解压到文件夹**再双击 `v2rayN.exe`（千万别在压缩包里直接双击运行）；
- **Mac 电脑**：M 系列芯片选 `v2rayN-macos-arm64.dmg`，老 Intel 芯片选 `v2rayN-macos-64.dmg`。

![v2rayN 官方下载版本红框指引](https://raw.githubusercontent.com/CatEacc/vps-xray-runbook/main/docs/images/guide_dl_v2rayn.png)

### 2. 导入订阅并开启上网
1. 复制你的订阅链接（`https://...`）或单条节点链接（`vless://...`）；
2. 点一下 v2rayN 主界面，直接按 **`Ctrl + V`** 粘贴；
3. 如果是订阅链接，点顶部 **`订阅分组 -> 更新当前订阅（不通过代理 / 通过代理）`** 刷出节点；
4. 点一下节点按 **回车**（或右键「设为活动服务器」）；
5. 主界面最底下一栏：系统代理选 **「自动配置系统代理」**，如果用 Claude Code / Cursor / 命令行工具，顺手打开底部的 **「启用 Tun」**。
   > **Mac 弹窗提示**：点开「启用 Tun」时如果弹出 **「系统的 sudo 密码」**，不是让你新设密码，直接输入你这台 **Mac 电脑平时开机解锁屏的密码**点确定即可（如果只用浏览器，也可以点取消并关掉「启用 Tun」，只留「自动配置系统代理」）。

### 3. 一键导入 AI 防漏分流规则（照这 3 张红框图点，一步别漏）
先复制下面这条防漏规则直链（自动屏蔽 UDP 443 QUIC、WebRTC STUN 与 280+ 风控遥测域，国内直连、AI 全家桶锁死代理）：

```text
https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/v2rayn_ai_antileak.json
```

进顶部 **`设置 -> 路由设置 -> 添加`**，照下面 3 张图依次操作：

1. **填别名**（如 `AI防漏`）-> 域名解析策略选 **`IPIfNonMatch`** -> 粘贴上方 `.json` 链接 -> **必须点顶部「从订阅 Url 中导入规则」**：

![v2rayN 防漏规则导入（1/3）：填别名、选 IPIfNonMatch、粘贴 JSON 链接、点顶部从订阅 Url 中导入](https://raw.githubusercontent.com/CatEacc/vps-xray-runbook/main/docs/images/v2rayn_rule_01_fill.png)

2. 弹窗问追加或替换时，新建的空规则集直接点 **「确定」**：

![v2rayN 防漏规则导入（2/3）：弹窗提示追加或替换时，新建空规则集直接点「确定」](https://raw.githubusercontent.com/CatEacc/vps-xray-runbook/main/docs/images/v2rayn_rule_02_confirm.png)

3. 确认下方列表已经刷出 `block` / `proxy` / `direct` 规则后，点右下角 **「确定」** 保存；最后回到主界面最底部，把路由下拉框切到刚建的 **`AI防漏`** 即可：

![v2rayN 防漏规则导入（3/3）：确认下方出现 AI 防漏与国内直连规则，点右下角「确定」保存，最后在主界面底部切换为该规则集](https://raw.githubusercontent.com/CatEacc/vps-xray-runbook/main/docs/images/v2rayn_rule_03_save.png)

> **如果切完 `AI防漏` 连不上（常见于 Mac 版刚装完）**：
> - 日志报 `failed to open geoip.dat`：先把底部临时切回「V4-全局」连上网 -> 点顶部「检查更新」-> 确认 `GeoFiles` 为 `On` 后点右下角 **「检查更新」**（别只点「仅检查」）-> 等下完再切回 `AI防漏` 点顶部「重启服务」；
> - Chrome 打开 Google 报 `ERR_QUIC_PROTOCOL_ERROR`：在地址栏输入 `chrome://flags/#enable-quic`，把第一项改为 `Disabled` 点右下角重启浏览器即永久解决。

---

## 二、Android 安卓手机：`v2rayNG`

### 1. 下载正版
打开 [v2rayNG 官方 Releases](https://github.com/2dust/v2rayNG/releases) -> 展开底部 `Assets`，绝大多数安卓手机照红框选 **`v2rayNG_x.x.x_arm64-v8a.apk`**（老机型装不上再选 `universal.apk`）：

![v2rayNG 官方下载版本红框指引](https://raw.githubusercontent.com/CatEacc/vps-xray-runbook/main/docs/images/guide_dl_v2rayng.png)

### 2. 导入订阅
1. 打开 v2rayNG -> 左上角 `≡` -> **订阅分组设置** -> 右上角 `+`；
2. 备注随便填，**可选地址（Url）** 粘进订阅链接，点右上角 `✓` 保存；
3. 回到首页 -> 右上角 `⋮` -> **更新订阅** -> 选中节点 -> 点右下角「V」按钮启动。

### 3. 导入 AI 防漏分流规则
安卓版没有「从 URL 导入规则」按钮，按下面 3 步操作：
1. 用手机浏览器打开 `https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/v2rayn_ai_antileak.json`，全选复制里面的全部文本；
2. 打开 v2rayNG -> 左上角 `≡` -> **路由设置** -> 右上角 `⋮` -> 点 **「从剪贴板导入规则」**；
3. 回到设置确认 **域名解析策略** 为 **`IPIfNonMatch`**，断开重连一次节点即可生效。

> **安卓防漏小提醒**：如果自检页提示 DNS 泄露或部分流量绕过代理，去手机 `系统设置 -> 网络与互联网（或更多连接）-> 私人 DNS` 设为 **关闭**（统一交由 `v2rayNG` 接管）；若节点不支持 IPv6，顺手在 `v2rayNG` 设置里关闭 IPv6 路由，防止运营商 IPv6 直连泄露。

---

## 三、iPhone / iPad：`Shadowrocket`（小火箭）

### 1. 导入订阅
- **先确认版本**：用外区 Apple ID 在 App Store 把小火箭更新到**最新版本**（老版本不兼容 Xray 新版后量子握手，会出现能 Ping 通但打不开网页）；
- **添加订阅**：首页右上角 `+` -> 第一行 **类型** 选 **`Subscribe（订阅）`** -> **URL** 粘贴订阅链接 -> 右上角 **完成**；
- **建议开启**：进底部 `设置 -> 订阅` 打开 **「打开时更新」**，以后线路维护切备线不用手动点刷新。

### 2. 导入 AI 防漏分流规则
1. 点底部 **配置（Config）** -> 右上角 `+` -> 粘贴下方链接点下载：
   ```text
   https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/shadowrocket_ai_antileak.conf
   ```
2. 点一下刚下好的 `shadowrocket_ai_antileak.conf`，选 **「使用配置」**；
3. 回到首页，确认顶部 **全局路由** 为 **「配置」**（不要选「代理」或「直连」），打开连接开关即可。

> **小火箭防漏与测速提醒**：
> - **从源头掐断 WebRTC STUN**：进底部 `设置 -> UDP` 打开 **「禁用 STUN」**（若平时需要用网页音视频通话，受影响时按需关回）；
> - **Safari 防绕过**：进手机 `系统设置 -> 顶部 Apple 账户 -> iCloud -> 专用代理`，关闭 **iCloud 专用代理（Private Relay）**，避免 Safari 流量走苹果中继而绕开小火箭；
> - **测速数字看哪项**：中转线路去 `设置 -> 延迟测试方法` 选 **Connect**；纯自建直连节点选 **TCP**。

---

## 四、`FlClash` / `Clash Party` / `Mihomo`（全端通用，最省心）

### 1. 下载与导入订阅
- 推荐客户端：[FlClash 官方 Releases](https://github.com/chen08209/FlClash/releases) 或 Clash Party（均基于最新 Mihomo 内核）；
- 打开客户端左侧 **配置（Profiles）** -> 粘贴订阅链接点 **导入（Import）** -> 选中该配置；
- 到 **代理（Proxies）** 页面选好节点，出站模式保持 **规则（Rule）**，电脑端建议同时开启 **系统代理 + TUN**，并在设置里打开 **「统一延迟」**。

### 2. 接入 AI 防漏分流规则
- **LooriHost 专属订阅**：服务端已默认内置防漏分流规则（禁 QUIC + 封 STUN + AI 走代理 + 国内直连），导入即用无需额外配置；
- **其他自建订阅**：可直接搭配 [`CatEacc/vps-clash-runbook`](https://github.com/CatEacc/vps-clash-runbook) 的 `override.js` 覆写脚本，或打开 [mihomo_ai_antileak.yaml](https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/mihomo_ai_antileak.yaml) 把其中的 `PROXY` 换成你自己的策略组名粘贴到 `rules:` 最前面。

---

## 五、导入完成后 10 秒验真（防漏最后一步）

1. **网页端 10 秒自检**：打开 [https://cateacc.github.io/check.html](https://cateacc.github.io/check.html)，确认出口 IP、Claude 支持地区、WebRTC 与时区全绿；
2. **Windows 本机 6 步深度防漏体检**（扫国内 IPv6 前缀 `240e/2408/2409`、本地镜像源与时区）：
   ```powershell
   irm https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/check.ps1 | iex
   ```
3. **多号隔离与 Claude Max 物理断网锁**：前往 [`CatEacc/ZeroLeak`](https://github.com/CatEacc/ZeroLeak)（提供 108KB 单文件轻量隔离与 Docker 双容器 `iptables OUTPUT DROP` 物理断网锁双模式）。
