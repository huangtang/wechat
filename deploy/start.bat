@echo off
setlocal
cd /d "%~dp0..\server"

if not exist "node_modules\" (
  echo Installing dependencies...
  call npm install
  if errorlevel 1 (
    echo npm install failed. Please install Node.js 18+ from https://nodejs.org
    pause
    exit /b 1
  )
)

if not exist "data\" mkdir data
if not exist "uploads\" mkdir uploads

if not exist "data\chat.db" (
  echo Seeding demo users alice/bob/carol password 1234 ...
  call npm run seed
)

set PORT=3080
set HOST=0.0.0.0
set JWT_SECRET=micro-chat-change-me-in-production

echo.
echo MicroChat server starting on http://0.0.0.0:3080
echo Local check : http://127.0.0.1:3080/api/health
echo Public check: http://110.40.155.43:3080/api/health
echo App login URL: http://110.40.155.43:3080
echo Keep this window open while the server is running.
echo.
node src\index.js
pause
