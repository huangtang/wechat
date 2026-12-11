# 在你的 Windows 电脑上跑服务端

云端 Agent **不能**直接启动你电脑上的进程。请把仓库拷到 Windows 后，在本机启动。

## 1. 准备

1. 安装 [Node.js 18+](https://nodejs.org)（勾选加入 PATH）
2. 把本项目放到 Windows，例如 `D:\micro-chat`
3. 确认存在 `server\` 和 `deploy\` 目录

## 2. 启动（任选一种）

### 方式 A：双击

双击：

```text
deploy\start.bat
```

### 方式 B：PowerShell

```powershell
cd D:\micro-chat
powershell -ExecutionPolicy Bypass -File .\deploy\start.ps1
```

看到类似输出即成功：

```text
MicroChat server listening on http://0.0.0.0:3080
```

浏览器打开：http://127.0.0.1:3080/api/health  
应返回 `{"ok":true,...}`

## 3. 手机 App 怎么连

1. 手机和电脑连 **同一个 Wi‑Fi**
2. 在 Windows 查本机局域网 IP：
   - `Win + R` → `cmd` → 输入 `ipconfig`
   - 看「无线局域网适配器 WLAN」的 **IPv4 地址**，例如 `192.168.1.8`
3. 手机 App 登录页服务器填：

```text
http://192.168.1.8:3080
```

（把 IP 换成你的）

4. 若连不上，在 Windows「Windows 安全中心 → 防火墙」放行 **入站 TCP 3080**，或临时关闭防火墙试一次。

## 4. 演示账号

| 用户 | 密码 |
|------|------|
| alice | 1234 |
| bob | 1234 |
| carol | 1234 |

也可在 App 里注册新账号。

## 5. 停止服务

在运行 `start.bat` / `start.ps1` 的黑窗口里按 `Ctrl + C`。
