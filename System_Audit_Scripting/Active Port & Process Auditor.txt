@echo off
title Port-to-Process Auditor
echo Network Security Project on Port Audit
echo Scanning active listening ports and mapping PIDs...
echo ======================================================
for /f "tokens=1,2,5" %%a in ('netstat -ano ^| findstr "LISTENING"') do (
    for /f "tokens=1" %%p in ('tasklist /fi "PID eq %%c" /nh') do (
        echo Protocol: %%a ^| Local Address: %%b ^| PID: %%c ^| Process: %%p
    )
)
pause
