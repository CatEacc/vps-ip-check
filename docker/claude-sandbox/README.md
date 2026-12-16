# Claude 双容器零泄露隔离沙箱（Docker Kill Switch）

> 用两个极轻量 Docker 容器在你自己电脑上搭出一间**无窗密室 + 单向防盗门**：即使外面代理软件崩溃、断网、切换节点，密室里的浏览器也会**当场物理级彻底断网（0 字节泄露）**，彻底杜绝代理抽风那 1~3 秒把国内真 IP / DNS / IPv6 漏给 Claude。

![Claude 双容器零泄露沙箱真机实拍](claude_sandbox_preview.png)

> **实机实测验证**：
> - `iptables -L OUTPUT` 策略锁死 `policy DROP`，强行绕过代理直连 `1.1.1.1` 返回 `exit 28`（100% 超时掐死，0 字节直连泄露）；
> - 走守门员代理出口稳定命中美国纯净住宅 IP，无 IPv6 网卡地址，容器内单标签直接打开纯净英文 `claude.ai/login`。

---

## 核心隔离机制

| 防护层 | 实现方式 | 解决什么痛点 |
| --- | --- | --- |
| **物理级断网锁（Kill Switch）** | `proxy-gate` 容器启动即锁定 `iptables -P OUTPUT DROP`，仅放行宿主机代理端口 | 代理软件崩溃、重连或电脑休眠唤醒瞬间 **0 字节直连泄露** |
| **无独立网卡寄生** | `claude-box` 使用 `network_mode: "service:proxy-gate"` | 工作容器本身无网卡、无直连路由、无法篡改网络规则 |
| **彻底消灭 IPv6 泄露** | `net.ipv6.conf.all.disable_ipv6=1` | 杜绝国内光猫 `240e:` / `2408:` / `2409:` IPv6 旁路泄露 |
| **浏览器层 DNS + WebRTC 焊死** | Chromium 启动强制 `--host-resolver-rules="MAP * ~NOTFOUND"` + 禁用非代理 UDP + 禁用 QUIC | 杜绝 WebRTC 与本地 DNS 偷跑 |
| **美国纯净环境 + 零本地软件痕迹** | 锁死 `TZ=America/Los_Angeles`、`LANG=en_US.UTF-8`，无微信/WPS/中文输入法进程 | 用本机浏览器打开 `http://127.0.0.1:3000` 即可直接打字，沙箱内零中国软件痕迹 |

---

## 30 秒一键启动

### 前提准备
1. 安装并启动免费的 **Docker Desktop**（Windows / macOS 通用）：https://www.docker.com/products/docker-desktop/
   - Windows 也可在管理员终端一行安装：`winget install -e --id Docker.DockerDesktop`
2. 在你的代理客户端（v2rayN / Clash / Shadowrocket）中**开启「允许来自局域网的连接（Allow LAN）」**（因为 Docker 容器需要通过 `host.docker.internal` 连接你本机的代理端口）。

### Windows 用户
直接双击本目录下的 **`start.bat`** -> 回车确认代理端口（v2rayN 默认 `10808`，Clash 默认 `7890`）-> 等待镜像拉取完成后，浏览器会自动打开 `http://127.0.0.1:3000`。

### macOS / Linux 用户
```bash
chmod +x start.sh && ./start.sh
```

停止沙箱（保留登录态 Cookie，下次打开免重登）：Windows 双击 `stop.bat`，Mac/Linux 执行 `docker compose down`。

---

## 眼见为实：2 步防漏实测验收

1. **正常态验收**：在沙箱网页浏览器（`http://127.0.0.1:3000`）里打开 `https://ip.sb`，确认显示为你的干净美国住宅 IP，且 `https://claude.ai` 正常加载。
2. **断网锁（Kill Switch）验收**：故意把外面真电脑的 v2rayN / Clash **直接关掉或断开连接** -> 立刻在沙箱浏览器里刷新 `ip.sb` 或打开任意网站 -> 你会看到页面**瞬间完全断网报错（绝不会切回你的国内宽带 IP）** -> 重新打开代理，沙箱自动恢复联网。

---

## 进阶用法：多账号防串号

想同时登第二个 Claude 账号互不干扰？
1. 直接把整个文件夹复制一份（如 `D:\Claude_Sandbox_2`）；
2. 修改 `docker-compose.yml` 里的两个 `container_name`（后面加 `-2`）；
3. 双击 `start.bat`，把「本地访问网页端口」改成 `3001`（配另一条独立代理端口更佳），即可同时在 `127.0.0.1:3000` 和 `127.0.0.1:3001` 互不串号地运行两个独立隔离环境。
