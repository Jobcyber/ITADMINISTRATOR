@echo off
echo =================================================================================================
echo 	This will Create a directory and enforces Windows native EFS encryption 
echo 		so only the current user account's certificate can read it.
echo =================================================================================================
title EFS Encrypted Vault Creator
set VAULT=%USERPROFILE%\Desktop\SecureVault
mkdir "%VAULT%" 2>nul
cipher /e /s:"%VAULT%"
echo Vault created and encrypted at %VAULT%.
echo Remember to back up your EFS certificate via certmgr.msc!
pause
