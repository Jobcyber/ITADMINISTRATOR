@echo off
title SysAdmin Control Panel

:MENU
cls
echo =====================================
echo      WINDOWS SYSADMIN TOOLKIT
echo =====================================
echo 1. Flush DNS Cache
echo 2. Check Active Network Connections
echo 3. Clean Temp Files
echo 4. Exit
echo =====================================
set /p choice="Select an option [1-4]: "

if "%choice%"=="1" goto FLUSHDNS
if "%choice%"=="2" goto NETSTAT
if "%choice%"=="3" goto CLEANTEMP
if "%choice%"=="4" goto EXIT

echo Invalid choice. Try again.
pause
goto MENU

:FLUSHDNS
echo.
echo [+] Flushing DNS Resolver Cache...
ipconfig /flushdns
pause
goto MENU

:NETSTAT
echo.
echo [+] Displaying Active Established Connections...
netstat -ano | findstr "ESTABLISHED"
pause
goto MENU

:CLEANTEMP
echo.
echo [+] Cleaning User Temporary Files...
del /q /f /s %TEMP%\* >nul 2>&1
echo [+] Cleanup complete!
pause
goto MENU

:EXIT
exit
