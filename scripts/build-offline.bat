@echo off
setlocal enabledelayedexpansion

rem Force the console codepage to GBK. javac reads the @sources.txt file
rem using the platform default charset, and "dir /s /b" writes it using the
rem console codepage; if the two differ, javac reports "file not found"
rem for paths containing Chinese characters.
chcp 936 >nul 2>nul

rem ============================================================
rem  Build script - does NOT need Maven, only JDK 8 + Tomcat 9.
rem  Edit JAVA_HOME / TOMCAT_HOME below if your paths are different.
rem  Output: target\score-management.war
rem
rem  NOTE: keep this file ASCII-only. Chinese text inside a .bat file
rem        gets cut at punctuation by cmd's codepage handling and
rem        breaks the script into garbage commands.
rem ============================================================

set "JAVA_HOME=C:\Program Files\Java\jdk1.8.0_261"
set "TOMCAT_HOME=D:\apache-tomcat-9.0.124"
set "M2=%USERPROFILE%\.m2\repository"

set "PROJECT_DIR=%~dp0.."
set "SRC=%PROJECT_DIR%\src\main\java"
set "WEBAPP=%PROJECT_DIR%\src\main\webapp"
set "RES=%PROJECT_DIR%\src\main\resources"
set "TARGET=%PROJECT_DIR%\target"
set "STAGE=%TARGET%\score-management"

if not exist "%JAVA_HOME%\bin\javac.exe" (
    echo [ERROR] javac not found: %JAVA_HOME%\bin\javac.exe
    echo         Please edit JAVA_HOME in this script.
    pause
    exit /b 1
)

if not exist "%TOMCAT_HOME%\lib\servlet-api.jar" (
    echo [ERROR] servlet-api.jar not found: %TOMCAT_HOME%\lib
    echo         Please edit TOMCAT_HOME in this script.
    pause
    exit /b 1
)

echo ============================================================
echo  [1/4] Clean old output
echo ============================================================
if exist "%STAGE%" rmdir /s /q "%STAGE%"
if exist "%TARGET%\classes" rmdir /s /q "%TARGET%\classes"
if exist "%TARGET%\score-management.war" del /q "%TARGET%\score-management.war"
if not exist "%TARGET%" mkdir "%TARGET%"
mkdir "%TARGET%\classes" 2>nul

echo ============================================================
echo  [2/4] Compile Java sources (UTF-8, target JDK 8)
echo ============================================================
dir /s /b "%SRC%\*.java" > "%TARGET%\sources.txt"
"%JAVA_HOME%\bin\javac.exe" -encoding UTF-8 -source 1.8 -target 1.8 -cp "%TOMCAT_HOME%\lib\servlet-api.jar" -d "%TARGET%\classes" @"%TARGET%\sources.txt"
if errorlevel 1 goto :fail
echo [OK] compile finished

echo ============================================================
echo  [3/4] Assemble webapp directory
echo ============================================================
xcopy "%WEBAPP%" "%STAGE%" /E /I /Y /Q >nul
mkdir "%STAGE%\WEB-INF\classes" 2>nul
mkdir "%STAGE%\WEB-INF\lib" 2>nul
xcopy "%TARGET%\classes" "%STAGE%\WEB-INF\classes" /E /I /Y /Q >nul
copy /y "%RES%\db.properties" "%STAGE%\WEB-INF\classes\" >nul

copy /y "%M2%\com\mysql\mysql-connector-j\8.0.33\mysql-connector-j-8.0.33.jar" "%STAGE%\WEB-INF\lib\" >nul 2>nul
if not exist "%STAGE%\WEB-INF\lib\mysql-connector-j-8.0.33.jar" echo [WARN] mysql driver jar missing, copy it into WEB-INF\lib manually
copy /y "%M2%\javax\servlet\jstl\1.2\jstl-1.2.jar" "%STAGE%\WEB-INF\lib\" >nul 2>nul
if not exist "%STAGE%\WEB-INF\lib\jstl-1.2.jar" echo [WARN] jstl jar missing, copy it into WEB-INF\lib manually

echo ============================================================
echo  [4/4] Package WAR
echo ============================================================
pushd "%STAGE%"
"%JAVA_HOME%\bin\jar.exe" -cf "%TARGET%\score-management.war" .
popd
if errorlevel 1 goto :fail

echo.
echo [OK] WAR generated: %TARGET%\score-management.war
echo Next: run scripts\deploy-to-tomcat.bat
echo.
pause
exit /b 0

:fail
echo.
echo [FAILED] build error, check messages above.
pause
exit /b 1
