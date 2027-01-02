# Claude 双容器零泄露隔离沙箱（零基础逐屏保姆教程）

> **推荐优先使用独立维护的新仓库 [CatEacc/ZeroLeak](https://github.com/CatEacc/ZeroLeak)**：本目录同步维护模式 B（轻量纯浏览器物理断网锁，端口 `3000`）；如需模式 A 免 Docker 单文件桌面工具、模式 C 完整 Linux 桌面或一键清空登录卷总控菜单，请直接使用 `CatEacc/ZeroLeak`。

这套方案用来解决一个最让人头疼的封号场景：平时挂着代理测什么都是绿的，但只要电脑休眠唤醒、代理软件闪退或切节点抽风 1 秒钟，后台进程就会顺着家里宽带裸奔出去，直接把中国 IP 和 DNS 漏给 Claude。

这里把环境拆成两个轻量容器：
- **守门员容器（`proxy-gate`）**：内置官方 `Xray-core`，启动时直接用 `iptables` 把所有外网出站封死（`OUTPUT DROP` + 全端口拦截 Docker 内置 DNS `127.0.0.11`），只留一条缝给你的海外节点 IP 和端口（支持多 IP 轮询池域名全量放行）。
- **浏览器密室（`claude-box`）**：压根没有自己的网卡，强行寄生在守门员后面（`network_mode: "service:proxy-gate"`），里面关掉 IPv6、锁死美国时区和纯英文系统，并注入 `--host-resolver-rules` 与企业策略封死非代理 WebRTC UDP 和 QUIC。你在自己电脑浏览器打开 `http://127.0.0.1:3000` 就能直接操作和打字。

![Claude 双容器零泄露沙箱真机实拍](claude_sandbox_preview.png)

---

## 第 1 步：把 Docker Desktop 装到 D 盘（不占 C 盘）

Windows 默认安装会把程序和好几个 G 的虚拟硬盘全塞进 C 盘。按下面这样装，全部放 D 盘：

1. 按 `Win + X`，选 **终端(管理员)** 或 **Windows PowerShell(管理员)**。
2. 复制下面整行命令粘贴进去回车（微软官方 `winget` 会直接从 `desktop.docker.com` 拉正版安装包并校验哈希）：

```powershell
winget install -e --id Docker.DockerDesktop --custom "install --accept-license --installation-dir=D:\Docker\Program --wsl-default-data-root=D:\Docker\Data"
```

看到红框里显示官方域名和「已成功安装」就完成了：

![第 1 步：管理员终端一键把 Docker Desktop 装到 D 盘实拍](images/step1_docker_install.png)

macOS 用户直接去官网下载安装包即可：https://www.docker.com/products/docker-desktop/

---

## 第 2 步：开启 Windows 虚拟机开关与 WSL

首次装 Docker 的 Windows 电脑，如果直接打开会提示缺少 `Virtual Machine Platform` 或 `WSL 需要更新`。直接在刚才那个**管理员 PowerShell** 窗口粘贴这两行回车：

```powershell
Enable-WindowsOptionalFeature -Online -FeatureName VirtualMachinePlatform -NoRestart
Enable-WindowsOptionalFeature -Online -FeatureName Microsoft-Windows-Subsystem-Linux -NoRestart
```

跑完后**重启一次电脑**。

重启回来打开 Docker Desktop，如果弹出「WSL 需要更新」，再在管理员终端跑一行：

```powershell
wsl --update
```

跑完点界面上蓝色的 **再试一次 / Retry** 按钮，等左下角小图标变成绿色 **引擎运行中 / Engine running** 就行（弹窗让登录 Docker 账号时直接点 Skip 跳过，不用注册）。同时顺手记下右下角的版本号（例如 `v4.103.0`），下一步汉化要用：

![第 2 步：WSL 更新提示与版本号位置红框实拍](images/step2_wsl_and_version.png)

---

## 第 3 步（可选）：给 Docker Desktop 装开源中文汉化包

全程只需要双击中文脚本（`start.bat` / `verify.bat` / `stop.bat`），不用看 Docker Desktop 英文界面，建议直接跳到第 4 步。如确需汉化，可使用开源项目 [asxez/DockerDesktop-CN](https://github.com/asxez/DockerDesktop-CN/releases)（务必核对版本号完全一致）：

1. 对照上一步记下的右下角版本号（例如 `4.103.0`），去 Releases 页面找到**完全一致的版本**，下载对应系统的汉化压缩包（Windows 选 `app-Windows-x86.zip`）。
2. **完全退出 Docker Desktop**（右下角托盘图标右键 Quit）。
3. 把下载好的压缩包解压到任意文件夹（比如 `D:\Docker\cn_patch\`），里面会有 `Docker Desktop.exe`、`app.asar`、`app.asar.unpacked`。
4. 在**管理员 PowerShell** 里先停止进程再覆盖（如果你装在 C 盘默认路径，把下面的 `D:\Docker\Program` 换成 `C:\Program Files\Docker\Docker`）：

```powershell
Get-Process | Where-Object { $_.ProcessName -match 'Docker' } | Stop-Process -Force -ErrorAction SilentlyContinue
Copy-Item 'D:\Docker\cn_patch\Docker Desktop.exe' 'D:\Docker\Program\frontend\Docker Desktop.exe' -Force
Copy-Item 'D:\Docker\cn_patch\app.asar' 'D:\Docker\Program\frontend\resources\app.asar' -Force
Copy-Item -Recurse 'D:\Docker\cn_patch\app.asar.unpacked\*' 'D:\Docker\Program\frontend\resources\app.asar.unpacked\' -Force
```

5. 重新双击桌面上的 Docker Desktop，界面即可变成中文（升级 Docker 大版本后会还原英文）。

---

## 第 4 步：30 秒一键拉起双容器沙箱

### Windows 用户
1. 下载本仓库后，进入 `docker/claude-sandbox/` 目录，双击 **`start.bat`**。
2. 脚本会让你选联网模式：
   - **选 `[1]`（强烈推荐）**：直接粘贴一条你的 `vless://` 节点链接（比如美国原生家宽节点）。容器内置官方 Xray 100% 纯全局走海外，完全不受你电脑外面 v2rayN / Clash「国内直连分流」的影响，外面照常刷抖音用微信、甚至关掉代理软件，沙箱里照样稳稳连美国。
   - **选 `[2]`**：接你电脑本机的代理端口（v2rayN 默认 `10808` / Clash 默认 `7890`；选这个模式前，记得在代理软件里打开 **允许来自局域网的连接 / Allow LAN**，且务必切为全局模式）。
3. 后面访问端口（默认 `3000`）和时区（默认 `America/Los_Angeles`）直接一路回车就行。
4. 首次启动会拉取镜像，大概半分钟到一分钟，拉完浏览器会自动打开 **`http://127.0.0.1:3000`**，直接进入隔离防漏自检页。

### macOS / Linux 用户
```bash
chmod +x start.sh && ./start.sh
```

平时不用时，Windows 双击 `stop.bat`（Mac/Linux 在本目录跑 `docker compose down`）就能停掉省内存。你的 Claude 登录 Cookie 保存在 Docker 命名卷里，下次双击 `start.bat` 秒开免重登。

---

## 第 5 步：一键中文验真（确认 0 泄露）

1. **直接跑 5 项一键验收脚本（推荐）**：
   - **Windows**：在 `docker/claude-sandbox/` 目录双击 **`verify.bat`**；
   - **macOS / Linux**：运行 `bash verify.sh`。
   - 自动验证：双容器存活 -> 物理断网锁强行直连 `1.1.1.1` 必被掐死 -> Docker 内置 DNS `127.0.0.11` 必被拦截 -> 海外 `ipinfo.io` 出口核验 -> 国内 `myip.ipip.net` 探针同样只显海外节点 IP。
2. **浏览器直观复核**：在沙箱浏览器内访问 `https://cateacc.github.io/check.html` 或 `https://myip.ipip.net`，海外与国内方向测出来的都只有你那一个海外节点 IP。
3. **手动单行命令复测物理断网锁（可选，需在 `docker/claude-sandbox/` 目录内执行）**：

```bash
docker compose exec -T proxy-gate curl -s --noproxy '*' --max-time 3 https://1.1.1.1
```

真机实测结果如下（上方红框是物理断网锁直接掐死直连，下方绿框是连国内探针 `myip.ipip.net` 也 100% 只显美国 IP）：

![第 5 步：双容器物理断网锁与 0 泄露真机验收实录](images/step5_verify_zero_leak.png)

---

## 进阶：一台电脑多开两个 Claude 账号不串号

1. 把整个 `claude-sandbox` 文件夹复制一份（比如叫 `claude-sandbox-2`）。启动脚本会根据文件夹名与路径哈希自动生成独立的 `COMPOSE_PROJECT_NAME`，两套容器与登录缓存卷自动隔离，**`docker-compose.yml` 一个字都不用改**。
2. 删掉新文件夹里复制过来的 `.env`（或启动时按提示输入 `r` 重新配置）。
3. 双击新文件夹里的 `start.bat`，换填另一条独立节点的 `vless://` 链接，把本地访问端口改成 `3001`。
4. 浏览器同时开 `http://127.0.0.1:3000` 和 `http://127.0.0.1:3001`，两套浏览器指纹、Cookie 和网络出口完全隔离。
