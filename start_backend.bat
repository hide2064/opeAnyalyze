@echo off
set BACKEND=%~dp0backend

if not exist "%BACKEND%\.venv\Scripts\python.exe" (
    echo [ERROR] .venv not found.
    echo   cd backend
    echo   python -m venv .venv
    echo   .venv\Scripts\activate
    echo   pip install -r requirements.txt
    pause
    exit /b 1
)

echo [INFO] Starting backend ... http://localhost:8000
echo [INFO] API docs         ... http://localhost:8000/docs
echo [INFO] Press Ctrl+C to stop.
echo.

"%BACKEND%\.venv\Scripts\python.exe" -m uvicorn app.main:app --reload --reload-dir "%BACKEND%" --app-dir "%BACKEND%" --port 8000

pause
