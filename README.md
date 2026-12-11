# 微聊 MicroChat

面向约 50 人以内团队的即时通讯：文字 / 图片 / 语音消息，以及一对一语音、视频通话。客户端为 Flutter（Android / iOS），交互参考微信；服务端部署在本机。

## 架构

- **server**：Node.js + Express + Socket.IO + SQLite
  - REST：注册登录、通讯录、历史消息、媒体上传
  - WebSocket：实时消息、输入状态、在线状态、WebRTC 信令
- **mobile**：Flutter
  - 会话列表 / 通讯录 / 我
  - 长按说话发语音、相册发图
  - 顶部语音/视频通话（WebRTC + 公网 STUN）

## 本机部署服务端

```bash
cd server
npm install
npm run seed   # 可选：alice / bob / carol，密码 1234
npm start      # 默认 0.0.0.0:3080
```

或使用脚本：

```bash
bash deploy/start.sh
```

健康检查：

```bash
curl http://127.0.0.1:3080/api/health
```

本机监听：`http://0.0.0.0:3080`。手机要连上，需要：

1. 云主机 / 防火墙放行入站 **TCP 3080**，或  
2. 同局域网用内网 IP，或  
3. 临时隧道：`cloudflared tunnel --url http://127.0.0.1:3080`，把输出的 `https://*.trycloudflare.com` 填进 App 登录页。

服务端已在本机用 `node src/index.js` 跑起来（端口 3080）。

## Flutter 客户端

```bash
cd mobile
flutter pub get
# 真机调试（将登录页服务器地址改成可访问的 IP）
flutter run
```

打包：

```bash
flutter build apk --release
flutter build ios --release   # 需 macOS + Xcode
```

登录页可修改服务器地址。演示账号：`alice` / `bob` / `carol`，密码均为 `1234`。

## 使用说明（微信式）

1. 底部三个 Tab：**微信**（会话）、**通讯录**、**我**
2. 通讯录点头像进入聊天；会话列表也可进入
3. 输入框旁麦克风图标切换「按住说话」发语音
4. 「+」支持拍照 / 拍视频；拍摄文件只进应用临时目录，发送成功后立即删除，不写入系统相册
5. 聊天页右上角电话 / 摄像头发起语音或视频通话；对方会弹起来电页
6. 对外伪装为「静读」电子书：内置书翻到第 10 页后，10 秒内依次点右上→左下→左上→右下角进入聊天；锁屏或 10 秒无操作回到书架；新消息通知只显示「发现新版本」

## 环境变量

| 变量 | 默认 | 说明 |
|------|------|------|
| `PORT` | `3080` | HTTP / Socket 端口 |
| `HOST` | `0.0.0.0` | 监听地址 |
| `JWT_SECRET` | 内置开发密钥 | 生产请务必更换 |

## 限制与说明

- 规模按 ~50 人设计，单机 SQLite 足够
- 音视频走点对点 WebRTC；复杂 NAT 场景可自建 TURN 并写入客户端 ICE 配置
- 当前为私有小群场景：通讯录展示全部注册用户，无好友申请流
