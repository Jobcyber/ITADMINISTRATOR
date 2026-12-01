@echo off
echo ==========================================================================================================
echo  Lists all installed Chromium/Edge extensions by ID so you can audit for malicious Web3 wallet drainers.
echo ==========================================================================================================
echo
title Browser Extension Auditor
set EXT_PATH=%LOCALAPPDATA%\Google\Chrome\User Data\Default\Extensions
echo Installed Chrome Extension IDs:
echo ===============================
for /d %%D in ("%EXT_PATH%\*") do echo Extension ID: %%~nxD
echo Verify these IDs against the official Chrome Web Store.
pause
