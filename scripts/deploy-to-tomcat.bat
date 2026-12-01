@echo off
setlocal

rem ============================================================
rem  Deploy script: copy WAR into Tomcat webapps and (re)start it.
rem  Edit JAVA_HOME / TOMCAT_HOME below if your paths are different.
rem  NOTE: keep this file ASCII-only (see build-offline.bat).
rem ============================================================

set "JAVA_HOME=C:\Program Files\Java\jdk1.8.0_261"
set "TOMCAT_HOME=D:\apache-tomcat-9.0.124"
set "PROJECT_DIR=%~dp0.."
set "WAR=%PROJECT_DIR%\target\score-management.war"

if not exist "%WAR%" (
    echo [ERROR] WAR not found: %WAR%
    echo         Run build-offline.bat first.
    pause
    exit /b 1
)

echo ============================================================
echo  [1/3] Stop Tomcat if running
echo ============================================================
call "%TOMCAT_HOME%\bin\shutdown.bat"
timeout /t 3 /nobreak >nul

echo ============================================================
echo  [2/3] Clean old deployment and copy new WAR
echo ============================================================
if exist "%TOMCAT_HOME%\webapps\score-management" rmdir /s /q "%TOMCAT_HOME%\webapps\score-management"
copy /y "%WAR%" "%TOMCAT_HOME%\webapps\" >nul
if errorlevel 1 (
    echo [ERROR] copy failed, check whether Tomcat is still running.
    pause
    exit /b 1
)

echo ============================================================
echo  [3/3] Start Tomcat
echo ============================================================
call "%TOMCAT_HOME%\bin\startup.bat"

echo.
echo [OK] wait 5 seconds, then open:
echo      http://localhost:8080/score-management/
echo.
timeout /t 5 /nobreak >nul
start "" "http://localhost:8080/score-management/"
exit /b 0
