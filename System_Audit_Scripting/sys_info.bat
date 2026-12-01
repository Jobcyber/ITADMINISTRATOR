@echo off
title System Reconnaissance Tool
color 0A

:: Set a custom variable
set ADMIN_NAME=Administrator

echo ==========================================
echo   SYSTEM AUDIT REPORT FOR %ADMIN_NAME%
echo ==========================================
echo.

:: Built-in Windows environment variables
echo Computer Name : %COMPUTERNAME%
echo Current User  : %USERNAME%
echo Current User  : %Time_Zone%
echo OS Architecture: %PROCESSOR_ARCHITECTURE%
echo.

echo [+] Gathering Network Configuration...
ipconfig | findstr /i "IPv4 Subnet Default"

echo.
echo Audit Complete.
pause
