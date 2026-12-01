@echo off
title ARP Spoofing Detector
echo ==========================================================================================
echo         Monitors the ARP cache for duplicate MAC addresses claiming different IPs 
echo                 (a primary indicator of Man-in-the-Middle attacks).
echo ==========================================================================================
setlocal enabledelayedexpansion
echo Checking ARP table for duplicate MAC addresses...
arp -a > "%temp%\arp_dump.txt"
for /f "tokens=1,2" %%a in ('findstr /r "[0-9a-f][0-9a-f]-[0-9a-f][0-9a-f]" "%temp%\arp_dump.txt"') do (
    findstr /c:"%%b" "%temp%\arp_dump.txt" | find /c /v "" > "%temp%\count.txt"
    set /p cnt=<"%temp%\count.txt"
    if !cnt! gtr 1 echo [ALERT] Duplicate MAC detected: %%b associated with IP %%a
)
del "%temp%\arp_dump.txt" "%temp%\count.txt"
echo Scan complete.
pause
