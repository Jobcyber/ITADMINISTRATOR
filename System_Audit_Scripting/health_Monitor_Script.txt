@echo off
setlocal EnableDelayedExpansion
title Enterprise Server Health & Log Monitor

:: ---------------------------------------------------------------
:: Build an ISO-safe timestamp that works on ANY locale
:: Uses WMIC OS LOCALDATETIME (format: YYYYMMDDHHMMSS.ffffff+000)
:: Falls back to PowerShell if WMIC is unavailable
:: ---------------------------------------------------------------
for /f "tokens=1 delims=." %%A in ('wmic os get localdatetime ^| findstr /r "^[0-9]"') do set DT=%%A

if not defined DT (
    for /f %%A in ('powershell -NoProfile -Command "Get-Date -Format yyyyMMdd"') do set DT=%%A00000000
)

set YYYY=%DT:~0,4%
set MM=%DT:~4,2%
set DD=%DT:~6,2%
set HH=%DT:~8,2%
set MIN=%DT:~10,2%
set SEC=%DT:~12,2%

set LOGFILE=%~dp0ServerHealth_%YYYY%-%MM%-%DD%.log
set STAMP=%YYYY%-%MM%-%DD% %HH%:%MIN%:%SEC%

:: ---------------------------------------------------------------
:: Header
:: ---------------------------------------------------------------
(
echo ================================================================
echo HEALTH CHECK EXECUTED AT %STAMP%
echo ================================================================
) >> "%LOGFILE%"

echo [1/3] Checking Logical Disk Free Space...
(
echo --- DISK SPACE ---
wmic logicaldisk get caption,freespace,size
) >> "%LOGFILE%" 2>&1

echo [2/3] Checking Critical Service Status (DHCP ^& DNS)...
(
echo --- CRITICAL SERVICES ---
sc query DHCPServer | findstr /i "STATE"
sc query DNS       | findstr /i "STATE"
sc query Dhcp      | findstr /i "STATE"
sc query Dnscache  | findstr /i "STATE"
) >> "%LOGFILE%" 2>&1

echo [3/3] Checking Last 5 System Errors from Event Log...
(
echo --- RECENT SYSTEM ERRORS ---
wevtutil qe System /c:5 /rd:true /f:text /q:"*[System[(Level=1 or Level=2)]]"
) >> "%LOGFILE%" 2>&1

:: ---------------------------------------------------------------
:: Done
:: ---------------------------------------------------------------
echo.
echo [+] Health audit complete.
echo     Report saved to: "%LOGFILE%"
echo.
pause
endlocal