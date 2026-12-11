$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "..\server")

function Ensure-Node {
  try {
    $v = node -v
    Write-Host "Node: $v"
  } catch {
    Write-Host "未检测到 Node.js。请先安装 Node.js 18+：https://nodejs.org" -ForegroundColor Red
    exit 1
  }
}

Ensure-Node

if (-not (Test-Path "node_modules")) {
  Write-Host "正在安装依赖..."
  npm install
}

New-Item -ItemType Directory -Force -Path "data","uploads" | Out-Null

if (-not (Test-Path "data\chat.db")) {
  Write-Host "初始化演示账号 alice/bob/carol ，密码 1234"
  npm run seed
}

$env:PORT = "3080"
$env:HOST = "0.0.0.0"
$env:JWT_SECRET = "micro-chat-change-me-in-production"

$ip = (Get-NetIPAddress -AddressFamily IPv4 |
  Where-Object { $_.IPAddress -notlike "127.*" -and $_.PrefixOrigin -ne "WellKnown" } |
  Select-Object -First 1 -ExpandProperty IPAddress)

Write-Host ""
Write-Host "服务启动中..."
Write-Host "本机健康检查: http://127.0.0.1:3080/api/health"
if ($ip) {
  Write-Host "手机请填: http://${ip}:3080"
}
Write-Host ""

node src/index.js
