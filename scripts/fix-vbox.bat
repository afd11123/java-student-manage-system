@echo off
rem ============================================================
rem  Fix VirtualBox cannot start VM  (Nahimic / A-Volute DLL injection)
rem
rem  HOW TO USE:
rem    Double-click this file. When UAC asks, click "Yes".
rem    It will re-launch itself elevated automatically.
rem
rem  This file is intentionally pure ASCII so that cmd.exe never
rem  mangles the path (the project folder name contains Chinese).
rem ============================================================
title Fix VirtualBox / Nahimic conflict

rem ---- self-elevate if not running as administrator ----
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo Requesting administrator privileges, please click "Yes" on the UAC dialog...
    powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

echo ============================================================
echo   Running as administrator, starting repair...
echo ============================================================
echo.

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0fix-vbox-nahimic.ps1"

echo.
echo Repair finished. Please REBOOT, then start the Ubuntu VM again.
echo.
pause
