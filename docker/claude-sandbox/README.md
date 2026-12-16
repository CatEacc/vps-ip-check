# Claude 双容器零泄露隔离沙箱（零基础保姆教程）

这套方案用来解决一个最让人头疼的封号场景：平时挂着代理测什么都是绿的，但只要电脑休眠唤醒、代理软件闪退或切节点抽风 1 秒钟，后台进程就会顺着家里宽带裸奔出去，直接把中国 IP 和 DNS 漏给 Claude。

这里把环境拆成两个轻量容器：
- **守门员容器（`proxy-gate`）**：内置最新版官方 `Xray-core`，启动时直接用 `iptables` 把所有外网出站封死（`OUTPUT DROP`），只留一条缝给你的海外节点 IP 和端口。
- **浏览器密室（`claude-box`）**：压根没有自己的网卡，强行寄生在守门员后面（`network_mode: "service:proxy-gate"`），里面关掉 IPv6、锁死洛杉矶时区和纯英文系统。你在自己电脑浏览器打开 `http://127.0.0.1:3000` 就能直接操作和打字。

![Claude 双容器零泄露沙箱真机实拍](claude_sandbox_preview.png)

> 实机验收数据：
> - 容器内强行绕过代理直连 `1.1.1.1`，直接超时掐死（`exit 28`，0 字节外泄）。
> - 连中国国内测速站（如 `myip.ipip.net`、`iplark.com` 国内探针），测出来的也只有你那一个美国住宅 IP，不会漏出家里宽带 IP。

---

## 第 1 步：把 Docker Desktop 装到 D 盘（不占 C 盘）

Windows 默认安装会把程序和好几个 G 的虚拟硬盘全塞进 C 盘。按下面这样装，全部放 D 盘：

1. 按 `Win + X`，选 **终端(管理员)** 或 **Windows PowerShell(管理员)**。
2. 复制下面整行命令粘贴进去回车（微软官方 `winget` 会直接从 `desktop.docker.com` 拉正版安装包并校验哈希）：

```powershell
winget install -e --id Docker.DockerDesktop --custom "install --accept-license --installation-dir=D:\Docker\Program --wsl-default-data-root=D:\Docker\Data"
```

macOS 用户直接去官网下载安装包即可：https://www.docker.com/products/docker-desktop/

---

## 第 2 步：开启 Windows 虚拟机开关与 WSL

首次装 Docker 的 Windows 电脑，如果直接打开会提示缺少 `Virtual Machine Platform` 或 `WSL 需要更新`。直接在刚才那个**管理员 PowerShell** 窗口粘贴这两行回车：

```powershell
Enable-WindowsOptionalFeature -Online -FeatureName VirtualMachinePlatform -NoRestart
Enable-WindowsOptionalFeature -Online -FeatureName Microsoft-Windows-Subsystem-Linux -NoRestart
```

跑完后**重启一次电脑**。

重启回来后，如果打开 Docker Desktop 提示 `WSL 需要更新`，再在管理员终端跑一行：

```powershell
wsl --update
```

跑完点界面上蓝色的 **再试一次 / Retry** 按钮，等左下角小图标变成绿色 **引擎运行中 / Engine running** 就行（弹窗让登录 Docker 账号时直接点 Skip 跳过，不用注册）。

---

## 第 3 步（可选）：给 Docker Desktop 装开源中文汉化包

看不惯英文界面的话，可以用 GitHub 上持续维护的高星开源汉化项目 [asxez/DockerDesktop-CN](https://github.com/asxez/DockerDesktop-CN/releases)（公开 GitHub Actions 自动从官方包替换词典构建）。

1. 先看一眼你 Docker Desktop 右下角的版本号（比如 `v4.103.0`）。
2. 去上面的 Releases 页面，找到**完全一致的版本号**，下载对应系统的汉化包（Windows 电脑选 `app-Windows-x86.zip`）。
3. **完全退出 Docker Desktop**（右下角托盘图标右键 Quit）。
4. 先把原版文件备份一下，再把解压出来的 `Docker Desktop.exe`、`app.asar`、`app.asar.unpacked` 覆盖到安装目录的 `frontend\` 下（装在 D 盘就是 `D:\Docker\Program\frontend\`，装在 C 盘默认是 `C:\Program Files\Docker\Docker\frontend\`）：
   - `Docker Desktop.exe` -> 覆盖 `frontend\Docker Desktop.exe`
   - `app.asar` 和 `app.asar.unpacked` -> 覆盖 `frontend\resources\`
5. 重新打开 Docker Desktop，界面直接变成纯中文。

> 注意：以后 Docker Desktop 升级大版本会还原成英文，等汉化仓库发对应新版本再覆盖一次即可。

---

## 第 4 步：30 秒一键拉起双容器沙箱

### Windows 用户
1. 下载本仓库后，进入 `docker/claude-sandbox/` 目录，双击 **`start.bat`**。
2. 脚本会让你选联网模式：
   - **选 `[1]`（强烈推荐）**：直接粘贴一条你的 `vless://` 节点链接（比如美国原生家宽节点）。容器内置 Xray 100% 纯全局走海外，完全不受你电脑外面 v2rayN / Clash「国内直连分流」的影响，外面照常刷抖音用微信、甚至关掉代理软件，沙箱里照样稳稳连美国。
   - **选 `[2]`**：接你电脑本机的代理端口（v2rayN 默认 `10808` / Clash 默认 `7890`；选这个模式前，记得在代理软件里打开 **允许来自局域网的连接 / Allow LAN**）。
3. 后面访问端口（默认 `3000`）和时区（默认 `America/Los_Angeles`）直接一路回车就行。
4. 首次启动会拉取容器镜像，大概半分钟到一分钟，拉完浏览器会自动打开 **`http://127.0.0.1:3000`**。

### macOS / Linux 用户
```bash
chmod +x start.sh && ./start.sh
```

平时不用时，Windows 双击 `stop.bat`（Mac/Linux 跑 `docker compose down`）就能停掉省内存。你的 Claude 登录 Cookie 保存在 Docker 命名卷里，下次双击 `start.bat` 秒开免重登。

---

## 第 5 步：两招验明真身（确认 0 泄露）

1. **查出口是不是纯单美国 IP**：在沙箱里的浏览器新开标签页访问 `https://iplark.com` 或 `https://myip.ipip.net`。用模式 `[1]`（内置 Xray）时，IPv6 显示无出口，IPv4 只会显示你那一个美国节点 IP，绝不会出现国内宽带 IP。
2. **测断网锁**：如果用模式 `[2]`，故意把电脑外面的代理软件关掉，再刷新沙箱里的网页——页面会立刻断网打不开，绝不会切回你家宽带。重新打开代理后自动恢复。

---

## 进阶：一台电脑多开两个 Claude 账号不串号

1. 把整个 `claude-sandbox` 文件夹复制一份（比如叫 `claude-sandbox-2`）。
2. 打开新文件夹里的 `docker-compose.yml`，把两个 `container_name` 后面都加上 `-2`。
3. 双击 `start.bat`，换填另一条独立节点的 `vless://` 链接，把本地访问端口改成 `3001`。
4. 浏览器同时开 `http://127.0.0.1:3000` 和 `http://127.0.0.1:3001`，两套浏览器指纹、Cookie、网络出口完全隔离。
