@echo off
setlocal EnableExtensions
title State Five - Interview ^& Evaluation Console

REM ===========================================================================
REM  State Five - Interview & Evaluation Console
REM  One-click launcher: MySQL -> Backend API -> Frontend
REM  Double-click this file to start the whole application.
REM ===========================================================================

set "ROOT=%~dp0"
set "MYSQLD=C:\Program Files\MySQL\MySQL Server 8.4\bin\mysqld.exe"
set "MYSQLDATA=C:\Users\Tusha\mysql-data"
set "WEB_URL=http://localhost:5173"
set "API_URL=http://localhost:4000/api/health"

echo ============================================================
echo    State Five - Interview ^& Evaluation Console
echo ============================================================
echo.

REM ---------------------------------------------------------------------------
REM  1. MySQL  (must be running before the API)
REM ---------------------------------------------------------------------------
echo [1/3] Checking MySQL on port 3306 ...
powershell -NoProfile -Command "if (Get-NetTCPConnection -State Listen -LocalPort 3306 -ErrorAction SilentlyContinue) { exit 0 } else { exit 1 }" >nul 2>&1
if errorlevel 1 (
    if not exist "%MYSQLD%" (
        echo    ERROR: mysqld.exe not found at:
        echo           %MYSQLD%
        echo    Edit the MYSQLD path at the top of this file and try again.
        echo.
        pause
        exit /b 1
    )
    echo    Starting MySQL server ...
    start "MySQL Server" "%MYSQLD%" --datadir="%MYSQLDATA%" --port=3306
    echo    Waiting for MySQL to become ready ...
    timeout /t 8 /nobreak >nul
) else (
    echo    MySQL is already running.
)

REM ---------------------------------------------------------------------------
REM  2. Backend API  (Express + MySQL)
REM ---------------------------------------------------------------------------
echo [2/3] Starting backend API on http://localhost:4000 ...
start "State Five - API" /D "%ROOT%backend" cmd /k "npm start"
timeout /t 5 /nobreak >nul

REM ---------------------------------------------------------------------------
REM  3. Frontend  (React + Vite)
REM ---------------------------------------------------------------------------
echo [3/3] Starting frontend on http://localhost:5173 ...
start "State Five - Web" /D "%ROOT%frontend" cmd /k "npm run dev"
timeout /t 4 /nobreak >nul

REM ---------------------------------------------------------------------------
REM  Open the browser
REM ---------------------------------------------------------------------------
start "" "%WEB_URL%"

echo.
echo ============================================================
echo   All set. Two server windows were opened:
echo.
echo     Web app : %WEB_URL%
echo     API     : %API_URL%
echo.
echo   Admin login : admin@statefive.local
echo   Password    : Admin@123
echo.
echo   The servers keep running in their own windows.
echo   Close those windows to stop the app.
echo ============================================================
echo.
pause
