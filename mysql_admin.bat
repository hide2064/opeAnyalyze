@echo off
:: ============================================================
::  mysql_admin.bat  --  MySQL 8.4 管理ツール（要管理者権限）
::
::  使い方:
::    mysql_admin.bat           -- メニュー表示
::    mysql_admin.bat setup     -- MySQL 初回セットアップ
::    mysql_admin.bat fix       -- データディレクトリ再初期化 + パスワード設定
::    mysql_admin.bat reset     -- skip-grant-tables 方式でパスワードリセット
::    mysql_admin.bat initfile  -- init-file 方式でパスワードリセット
:: ============================================================
net session >nul 2>&1
if errorlevel 1 (
    echo Requesting administrator privileges...
    powershell -Command "Start-Process '%~f0' %1 -Verb RunAs"
    exit /b
)
powershell -ExecutionPolicy Bypass -File "%~dp0mysql_admin.ps1" -Action "%~1"
pause
