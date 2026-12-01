@echo off
echo ==================================================================================
echo Audits the local Administrators group to detect unauthorized privilege escalation.
echo ==================================================================================
title Local Administrators Watchdog
echo Current members of the Local Administrators group:
echo ================================================
net localgroup Administrators
pause
