@echo off
setlocal EnableExtensions
title Windows System Performance Audit

set "ROOT=C:\ITAutomation"
set "REPORTDIR=%ROOT%\Reports"
set "LOGDIR=%ROOT%\Logs"

if not exist "%REPORTDIR%" mkdir "%REPORTDIR%"
if not exist "%LOGDIR%" mkdir "%LOGDIR%"

for /f %%H in ('hostname') do set "HOSTNAME=%%H"
for /f %%D in ('powershell -NoProfile -Command "Get-Date -Format yyyyMMdd_HHmmss"') do set "STAMP=%%D"

set "REPORT=%REPORTDIR%\%HOSTNAME%_Performance_%STAMP%.txt"
set "CSV=%REPORTDIR%\%HOSTNAME%_Metrics_%STAMP%.csv"
set "LOG=%LOGDIR%\Audit_Run.log"

echo Starting Windows System Performance Audit...
echo Audit started: %date% %time%>>"%LOG%"
echo Host: %HOSTNAME%>>"%LOG%"

echo ================================================== > "%REPORT%"
echo WINDOWS SYSTEM PERFORMANCE AUDIT >> "%REPORT%"
echo Hostname: %HOSTNAME% >> "%REPORT%"
echo Audit time: %date% %time% >> "%REPORT%"
echo ================================================== >> "%REPORT%"

echo [1/8] Gathering system information...
echo [1] SYSTEM INFORMATION >> "%REPORT%"
systeminfo >> "%REPORT%" 2>&1
echo.>>"%REPORT%"

echo [2/8] Listing running processes...
echo [2] RUNNING PROCESSES >> "%REPORT%"
tasklist /fo table >> "%REPORT%" 2>&1
echo.>>"%REPORT%"

echo [3/8] Checking disk capacity...
echo [3] DISK CAPACITY >> "%REPORT%"
powershell -NoProfile -Command "Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' | Select-Object DeviceID,VolumeName,@{N='SizeGB';E={[math]::Round($_.Size/1GB,2)}},@{N='FreeGB';E={[math]::Round($_.FreeSpace/1GB,2)}},@{N='FreePercent';E={[math]::Round(100*$_.FreeSpace/$_.Size,2)}} | Format-Table -AutoSize" >> "%REPORT%" 2>&1
echo.>>"%REPORT%"

echo [4/8] Summarizing memory usage...
echo [4] MEMORY SUMMARY >> "%REPORT%"
powershell -NoProfile -Command "$o=Get-CimInstance Win32_OperatingSystem; $total=[math]::Round($o.TotalVisibleMemorySize/1024,2); $free=[math]::Round($o.FreePhysicalMemory/1024,2); $used=[math]::Round($total-$free,2); $pct=[math]::Round(100*$used/$total,2); 'Total RAM GB: '+$total; 'Free RAM GB: '+$free; 'Used RAM GB: '+$used; 'Memory used percent: '+$pct" >> "%REPORT%" 2>&1
echo.>>"%REPORT%"

echo [5/8] Sampling CPU metrics...
echo [5] CPU SAMPLE >> "%REPORT%"
powershell -NoProfile -Command "Get-CimInstance Win32_Processor | Select-Object Name,NumberOfCores,NumberOfLogicalProcessors,LoadPercentage | Format-List" >> "%REPORT%" 2>&1
echo.>>"%REPORT%"

echo [6/8] Calculating system uptime...
echo [6] UPTIME >> "%REPORT%"
powershell -NoProfile -Command "$o=Get-CimInstance Win32_OperatingSystem; 'Last boot: '+$o.LastBootUpTime; 'Uptime: '+((Get-Date)-$o.LastBootUpTime)" >> "%REPORT%" 2>&1
echo.>>"%REPORT%"

echo [7/8] Running threshold checks...
echo [7] THRESHOLD CHECKS >> "%REPORT%"
powershell -NoProfile -Command "$o=Get-CimInstance Win32_OperatingSystem; $freePct=100*$o.FreePhysicalMemory/$o.TotalVisibleMemorySize; if($freePct -lt 15){'WARNING: Free memory below 15 percent'}else{'Memory free percentage OK'}; Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' | ForEach-Object { $p=100*$_.FreeSpace/$_.Size; if($p -lt 15){'WARNING: '+$_.DeviceID+' free space below 15 percent'}else{$_.DeviceID+' disk free percentage OK'}}" >> "%REPORT%" 2>&1

echo [8/8] Exporting metrics to CSV...
echo Hostname,AuditTimestamp,CPUName,CPUReportedLoad,TotalRAMGB,FreeRAMGB,MemoryFreePercent,DiskDrive,DiskSizeGB,DiskFreeGB,DiskFreePercent > "%CSV%"
powershell -NoProfile -Command "$h=$env:COMPUTERNAME; $ts=Get-Date -Format o; $cpu=Get-CimInstance Win32_Processor | Select-Object -First 1; $os=Get-CimInstance Win32_OperatingSystem; $total=[math]::Round($os.TotalVisibleMemorySize/1024/1024,2); $free=[math]::Round($os.FreePhysicalMemory/1024/1024,2); $mp=[math]::Round(100*$os.FreePhysicalMemory/$os.TotalVisibleMemorySize,2); Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' | ForEach-Object { [pscustomobject]@{Hostname=$h;AuditTimestamp=$ts;CPUName=$cpu.Name;CPUReportedLoad=$cpu.LoadPercentage;TotalRAMGB=$total;FreeRAMGB=$free;MemoryFreePercent=$mp;DiskDrive=$_.DeviceID;DiskSizeGB=[math]::Round($_.Size/1GB,2);DiskFreeGB=[math]::Round($_.FreeSpace/1GB,2);DiskFreePercent=[math]::Round(100*$_.FreeSpace/$_.Size,2)} } | ConvertTo-Csv -NoTypeInformation | Select-Object -Skip 1" >> "%CSV%" 2>&1

echo Report created: %REPORT%>>"%LOG%"
echo CSV created: %CSV%>>"%LOG%"
echo Audit completed: %date% %time%>>"%LOG%"

echo.
echo ==================================================
echo Audit complete!
echo Report: %REPORT%
echo CSV: %CSV%
echo ==================================================
echo.

endlocal
pause
exit /b 0
