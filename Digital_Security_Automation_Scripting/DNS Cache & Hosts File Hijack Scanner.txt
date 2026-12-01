@echo off
echo ==============================================================================================
echo Dumps the local DNS resolver cache and checks the Windows hosts file for unauthorized redirections.
echo ==============================================================================================
title DNS & Hosts Integrity Check
echo === Non-Commented Entries in HOSTS File ===
findstr /v /b "#" "%SystemRoot%\System32\drivers\etc\hosts" | findstr /r "."
echo.
echo === Active DNS Cache Records ===
ipconfig /displaydns | findstr "Record Name"
pause
