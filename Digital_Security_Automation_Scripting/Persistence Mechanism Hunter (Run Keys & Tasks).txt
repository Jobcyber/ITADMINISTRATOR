@echo off
echo ===========================================================================================
echo  	Audits common registry autostart locations where malware establishes persistence.
echo ===========================================================================================
title Registry Persistence Auditor
echo === HKCU Run Keys ===
reg query "HKCU\Software\Microsoft\Windows\CurrentVersion\Run"
echo === HKLM Run Keys ===
reg query "HKLM\Software\Microsoft\Windows\CurrentVersion\Run"
echo === Non-Microsoft Scheduled Tasks ===
schtasks /query /fo LIST | findstr /i "TaskName:" | findstr /v /i "Microsoft"
pause
