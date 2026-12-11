#!/usr/bin/env bash
# 在公网云主机 110.40.155.43 上执行本脚本（网页终端 / 本地 SSH 均可）
set -euo pipefail

PORT="${PORT:-3080}"
HOST="${HOST:-0.0.0.0}"
APP_DIR="${APP_DIR:-$HOME/micro-chat}"
REPO_URL="${REPO_URL:-https://origin.cursor.com/git/bo-li-nn8gc/tmp-f5849882fa62efe7.git}"
BRANCH="${BRANCH:-cursor/wechat-like-chat-app-4bb8}"

echo "==> 目标目录: $APP_DIR"
mkdir -p "$APP_DIR"

if ! command -v node >/dev/null 2>&1; then
  echo "==> 安装 Node.js 20"
  if command -v apt-get >/dev/null 2>&1; then
    curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -
    sudo apt-get install -y nodejs
  else
    echo "请先手动安装 Node.js 18+"
    exit 1
  fi
fi

echo "==> Node: $(node -v)"

if [ ! -d "$APP_DIR/.git" ]; then
  echo "==> 克隆代码"
  git clone --branch "$BRANCH" "$REPO_URL" "$APP_DIR" || {
    echo "git clone 失败。也可把本仓库打包上传到 $APP_DIR 后重试。"
    exit 1
  }
else
  echo "==> 更新代码"
  git -C "$APP_DIR" fetch origin "$BRANCH"
  git -C "$APP_DIR" checkout "$BRANCH"
  git -C "$APP_DIR" pull --ff-only origin "$BRANCH" || true
fi

cd "$APP_DIR/server"
npm install
mkdir -p data uploads
npm run seed || true

export PORT HOST
export JWT_SECRET="${JWT_SECRET:-micro-chat-change-me-in-production}"

# 后台常驻
if command -v tmux >/dev/null 2>&1; then
  tmux has-session -t microchat 2>/dev/null && tmux kill-session -t microchat || true
  tmux new-session -d -s microchat "cd '$APP_DIR/server' && PORT=$PORT HOST=$HOST JWT_SECRET=$JWT_SECRET node src/index.js"
  echo "==> 已在 tmux 会话 microchat 中启动"
else
  nohup node src/index.js >"$APP_DIR/server/server.log" 2>&1 &
  echo $! >"$APP_DIR/server/server.pid"
  echo "==> 已 nohup 启动, pid=$(cat "$APP_DIR/server/server.pid")"
fi

sleep 1
curl -s "http://127.0.0.1:${PORT}/api/health" || true
echo
echo "完成。手机登录地址: http://110.40.155.43:${PORT}"
echo "演示账号: alice / bob / carol  密码: 1234"
