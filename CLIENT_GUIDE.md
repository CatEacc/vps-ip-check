# 四端客户端订阅导入与 AI 防漏分流教程

> 适用软件：**电脑 v2rayN**、**安卓 v2rayNG**、**iPhone 小火箭（Shadowrocket）**、**Clash Verge Rev / FlClash / Mihomo**。
> 配套防漏规则仓库：[CatEacc/vps-ip-check](https://github.com/CatEacc/vps-ip-check)

用 Claude / ChatGPT / Gemini / Cursor 时，光有干净节点或住宅家宽还不够。如果客户端没拦截 UDP 443（QUIC）和 WebRTC STUN，或者漏掉了风控遥测域名（如 `datadoghq.com`、`statsig.com`、`sentry.io`），浏览器照样会悄悄走国内直连暴露真实 IP。按下面对应客户端配一次，以后永久生效。

---

## 一、Clash Verge Rev / FlClash / Mihomo（最省心）

### 1. 导入订阅
1. 复制你的订阅链接（`https://...`）。
2. 打开客户端左侧 **配置（Profiles）**，把链接粘进顶部输入框，点 **导入（Import）**。
3. 点一下刚导入的配置文件设为当前激活，去 **代理（Proxies）** 页面选中你的线路，顶部模式确认选 **规则（Rule）**。

### 2. 接入 AI 防漏分流规则
- 如果你用的是 **LooriHost 专属订阅**，服务端已经默认内置了 278 条防漏规则（禁 QUIC + 封 STUN + AI 全家桶走代理 + 国内 IP 直连），导入就能直接用，不用手动折腾。
- 如果你用的是其他自建订阅，打开 [mihomo_ai_antileak.yaml](https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/mihomo_ai_antileak.yaml)，把里面的 `PROXY` 替换成你自己的策略组名，粘贴到你配置的 `rules:` 最前面保存即可。

---

## 二、电脑 v2rayN（Windows / macOS / Linux）

### 1. 导入订阅
1. 复制你的订阅链接（注意：**不要去下载浏览器或 TG 弹出的预览文件**，只复制蓝色网址本身）。
2. 打开 v2rayN 主界面，直接按 **`Ctrl + V`** 粘贴。
3. 点顶部 **订阅分组 -> 更新当前订阅（不通过代理 / 通过代理）**，刷出节点后右键「设为活动服务器」，底部开启 **系统代理** 或 **Tun 模式**（用 Claude Code / Cursor / 终端工具建议直接开 Tun）。

### 2. 导入 AI 防漏分流规则（最容易漏点按钮的一步）
规则直链：
```text
https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/v2rayn_ai_antileak.json
```

按这 5 步走，一步别漏：
1. 顶部点 **设置 -> 路由设置**。
2. 点左上角 **添加**，进入「规则集设置」窗口。
3. **第一行「别名」一定要填**（比如写 `AI防漏`）；**「域名解析策略」**选 **`IPIfNonMatch`**；下方「最终出站」保持默认的 **`proxy`**（旁边那行“可以填写配置别名，请确保存并唯一”只是输入框提示，不用管）。
4. 把上面的 `.json` 链接粘进 **「可选地址 (Url)」**，然后**必须点一下窗口顶部第 4 个按钮「从订阅 Url 中导入规则」**。
5. 等底下「规则列表」刷出多行 `block` / `proxy` / `direct` 规则后，再点右下角 **确定** 保存。回到主界面底部，把路由下拉框切到你刚建的 **`AI防漏`** 即可。

> 避坑：很多人只把链接粘进了输入框就直接点「确定」，结果规则列表是空的。一定要先点顶部「从订阅 Url 中导入规则」，看到底下刷出规则再保存。

---

## 三、安卓 v2rayNG

### 1. 导入订阅
1. 打开 v2rayNG -> 左上角菜单 -> **订阅分组设置** -> 右上角 `+`。
2. 备注随便填，**可选地址（Url）**粘进你的订阅链接，点右上角勾保存。
3. 回到首页 -> 右上角三个点 -> **更新订阅** -> 选中节点并点右下角连接。

### 2. 导入 AI 防漏分流规则
1. 先用手机浏览器打开下面这个链接，全选复制里面的全部文本：
   ```text
   https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/v2rayn_ai_antileak.json
   ```
2. 回到 v2rayNG -> 左上角菜单 -> **设置 -> 路由设置（自定义规则）**。
3. 点右上角三个点 -> **从剪贴板导入规则** -> 确认保存。
4. 回到设置里把 **域名解析策略** 改成 **`IPIfNonMatch`**，断开重连一下节点生效。

---

## 四、iPhone / iPad 小火箭（Shadowrocket）

### 1. 导入订阅
- **扫码导入**：如果你拿到的是小火箭专属 `sub://` 二维码，直接点首页左上角「扫一扫」就能自动建好订阅。
- **手动粘贴**：点首页右上角 `+` -> 第一行 **类型** 改成 **`Subscribe（订阅）`** -> **URL** 粘贴订阅链接 -> 右上角 **完成**。
- 顺手去右下角 **设置 -> 订阅** 里打开 **「打开时更新」**，以后换中转或切备线时不用手动刷新。

### 2. 导入 AI 防漏分流规则
1. 点底部 **配置（Config）** -> 右上角 `+` -> 粘贴下面链接点下载：
   ```text
   https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/shadowrocket_ai_antileak.conf
   ```
2. 点一下刚下好的 `shadowrocket_ai_antileak.conf`，选 **使用配置**。
3. 回到 **首页**，把顶部的 **全局路由** 选成 **「配置」**，打开连接开关。

> 避坑：
> - 导完防漏规则后，全局路由必须选 **「配置」** 规则才会生效（选「代理」会绕过分流规则，连国内 App 也全走海外节点）。
> - 如果导入 `VLESS + REALITY + Vision` 节点后测速一直超时，先去 App Store 确认小火箭已更新到最新版（多年前共享 ID 下的老版本不支持 `xtls-rprx-vision` 流控）。

---

## 五、10 秒自检是否漏流

配完之后顺手确认两件事：
1. 打开 [browserleaks.com/webrtc](https://browserleaks.com/webrtc)，确认没有露出你的国内宽带公网 IP。
2. 电脑端可一键运行本仓库的检测脚本 [check.ps1](https://github.com/CatEacc/vps-ip-check) / `check.sh`，核对出口 IP 类型和 AI 平台连通性。
