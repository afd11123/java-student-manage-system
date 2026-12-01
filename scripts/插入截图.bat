@echo off
chcp 65001 >nul
rem ============================================================
rem  把 screenshots 目录里的截图自动插进 8 份实验报告
rem  用法：先把图按 编号-序号.png 命名放进 screenshots 文件夹，再双击本文件
rem ============================================================
set "PY=C:\Users\刘明雄\.dsh\dsh-runtimes\dsh-primary-runtime\dependencies\python\python.exe"
set "SCRIPT=%~dp0..\tools\insert_shots.py"

if not exist "%PY%" (
    echo [错误] 找不到 Python：%PY%
    pause & exit /b 1
)
if not exist "%SCRIPT%" (
    echo [错误] 找不到脚本：%SCRIPT%
    pause & exit /b 1
)

"%PY%" "%SCRIPT%"
echo.
pause
