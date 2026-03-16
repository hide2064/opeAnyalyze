@echo off
:: ============================================================
::  start.bat  --  opeAnyalyze 起動スクリプト
::
::  使い方:
::    start.bat           -- バックエンド + フロントエンドを別ウィンドウで起動
::    start.bat backend   -- バックエンドのみ起動
::    start.bat frontend  -- フロントエンドのみ起動
:: ============================================================
setlocal

set MODE=%~1
if "%MODE%"=="" set MODE=all

:: ── all: 両方を別ウィンドウで起動 ──────────────────────────
if /i "%MODE%"=="all" (
    echo [INFO] Launching backend and frontend in separate windows...
    start "opeAnyalyze - Backend"  cmd /k "%~f0" backend
    timeout /t 3 /nobreak > nul
    start "opeAnyalyze - Frontend" cmd /k "%~f0" frontend
    goto :eof
)

:: ── backend ────────────────────────────────────────────────
if /i "%MODE%"=="backend" (
    set BACKEND=%~dp0backend
    if not exist "%BACKEND%\.venv\Scripts\python.exe" (
        echo [ERROR] .venv not found. Run the following first:
        echo   cd backend
        echo   python -m venv .venv
        echo   .venv\Scripts\activate
        echo   pip install -r requirements.txt
        pause
        exit /b 1
    )
    echo [INFO] Starting backend  ... http://localhost:8000
    echo [INFO] API docs          ... http://localhost:8000/docs
    echo [INFO] Press Ctrl+C to stop.
    echo.
    "%BACKEND%\.venv\Scripts\python.exe" -m uvicorn app.main:app ^
        --reload --reload-dir "%BACKEND%" --app-dir "%BACKEND%" --port 8000
    pause
    goto :eof
)

:: ── frontend ───────────────────────────────────────────────
if /i "%MODE%"=="frontend" (
    set FRONTEND=%~dp0frontend
    cd /d "%FRONTEND%"
    if not exist node_modules (
        echo [INFO] node_modules not found. Running npm install...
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
    goto :eof
)

echo Usage: start.bat [all^|backend^|frontend]
exit /b 1
