# 在 Windows 云主机（公网 IP: 110.40.155.43）部署

当前 Cursor Agent **不能直接登录你的 Windows 云主机**（未开通/拒绝 SSH 22）。请你在该云主机上用 **远程桌面 RDP** 登录后操作。

## 1. 安装 Node.js

1. 打开 https://nodejs.org
2. 下载并安装 **LTS（18+）**
3. 安装时勾选 **Add to PATH**
4. 新开一个 `cmd`，执行：

```bat
node -v
npm -v
```

有版本号即可。

## 2. 拿到代码

任选一种：

- 把整个项目文件夹拷到云主机，例如 `C:\micro-chat`
- 或用 git（若已安装）：

```bat
cd C:\
git clone -b cursor/wechat-like-chat-app-4bb8 https://origin.cursor.com/git/bo-li-nn8gc/tmp-f5849882fa62efe7.git micro-chat
```

确保存在：

```text
C:\micro-chat\server\
C:\micro-chat\deploy\start.bat
```

## 3. 放行 Windows 防火墙 3080

以管理员打开 PowerShell：

```powershell
New-NetFirewallRule -DisplayName "MicroChat 3080" -Direction Inbound -Protocol TCP -LocalPort 3080 -Action Allow
```

云厂商控制台安全组也要放行 **入站 TCP 3080**（你说已加即可）。

## 4. 启动服务

双击：

```text
C:\micro-chat\deploy\start.bat
```

或在 cmd：

```bat
cd C:\micro-chat\server
npm install
npm run seed
set PORT=3080
set HOST=0.0.0.0
node src\index.js
```

看到：

```text
MicroChat server listening on http://0.0.0.0:3080
```

## 5. 验证

在云主机浏览器打开：

```text
http://127.0.0.1:3080/api/health
```

在你手机浏览器打开：

```text
http://110.40.155.43:3080/api/health
```

应返回类似：`{"ok":true,"service":"micro-chat",...}`

## 6. App 登录

- 服务器地址：`http://110.40.155.43:3080`
- 账号：`alice` / `bob` / `carol`
- 密码：`1234`

## 常见问题

| 现象 | 处理 |
|------|------|
| 本机 health 通、手机不通 | 再查云厂商安全组 + Windows 防火墙入站 3080 |
| `node` 不是内部命令 | 重装 Node 并勾选 PATH，重开终端 |
| 端口被占用 | `netstat -ano | findstr :3080` 后结束占用进程 |
| 黑窗口关了服务就停 | 保持 `start.bat` 窗口开着，或用 NSSM/任务计划常驻 |

## 需要我远程代部署时

请在这台 Windows 云主机开通一种远程方式并告知我：

- RDP（你自己操作按上文即可），或  
- OpenSSH Server（放行 22），或  
- WinRM  

否则我只能把脚本准备好，无法在你的 Windows 云主机上直接点启动。
