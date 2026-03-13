@echo off
echo [INFO] Starting backend and frontend in separate windows ...
start "opeAnyalyze - Backend"  cmd /k "%~dp0start_backend.bat"
timeout /t 3 /nobreak > nul
start "opeAnyalyze - Frontend" cmd /k "%~dp0start_frontend.bat"
