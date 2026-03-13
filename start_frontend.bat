@echo off
set FRONTEND=%~dp0frontend

cd /d "%FRONTEND%"

if not exist node_modules (
    echo [INFO] node_modules not found. Running npm install ...
    npm install
    if errorlevel 1 (
        echo [ERROR] npm install failed.
        pause
        exit /b 1
    )
)

echo [INFO] Starting frontend ... http://localhost:5173
echo [INFO] Press Ctrl+C to stop.
echo.

npm run dev

pause
