#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT/server"
export PORT="${PORT:-3080}"
export HOST="${HOST:-0.0.0.0}"
export JWT_SECRET="${JWT_SECRET:-micro-chat-change-me-in-production}"

if [[ ! -d node_modules ]]; then
  npm install
fi

mkdir -p data uploads
echo "Starting MicroChat on ${HOST}:${PORT}"
exec node src/index.js
