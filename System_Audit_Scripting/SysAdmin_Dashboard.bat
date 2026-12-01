@echo off
setlocal EnableExtensions
title Organization System Administrator Dashboard
color 0B

:: Set up directories
set "ROOT=C:\ITAutomation"
set "REPORTDIR=%ROOT%\Reports"
set "LOGDIR=%ROOT%\Logs"
set "SCRIPTDIR=%ROOT%\Scripts"

if not exist "%REPORTDIR%" mkdir "%REPORTDIR%"
if not exist "%LOGDIR%" mkdir "%LOGDIR%"
if not exist "%SCRIPTDIR%" mkdir "%SCRIPTDIR%"

set "LOG=%LOGDIR%\Admin_Operations.log"

:: Create clean PowerShell helper scripts so CMD never crashes on special characters
call :BUILD_PS_MODULES

echo [%date% %time%] Dashboard launched by %USERNAME% on %COMPUTERNAME% >> "%LOG%"

:MENU
cls
echo ============================================================================
echo               ORGANIZATION SYSTEM ADMINISTRATOR DASHBOARD
echo   Host: %COMPUTERNAME%   ^|   User: %USERNAME%   ^|   Date: %date%
echo ============================================================================
echo.
echo   [1] Run Full System Performance Audit (TXT + CSV)
echo   [2] Scan Local Network ^& List All Connected Devices (IP, MAC, Hostname)
echo   [3] Check Critical Windows Services ^& System Event Errors
echo   [4] Generate Master HTML Dashboard Report (Opens in Browser)
echo   [5] Remote Device Actions (Port Scan, Remote Specs, Remote Restart)
echo   [6] View Administrator Operations Log
echo   [7] Open Reports Folder
echo   [0] Exit
echo.
echo ============================================================================
set /p "CHOICE=Select an operation [0-7]: "

if "%CHOICE%"=="1" goto AUDIT
if "%CHOICE%"=="2" goto NETSCAN
if "%CHOICE%"=="3" goto SERVICES
if "%CHOICE%"=="4" goto HTMLREPORT
if "%CHOICE%"=="5" goto REMOTE
if "%CHOICE%"=="6" goto VIEWLOG
if "%CHOICE%"=="7" goto OPENFOLDER
if "%CHOICE%"=="0" goto EXIT

echo Invalid selection. Please enter a number from 0 to 7.
timeout /t 2 >nul
goto MENU

:: ----------------------------------------------------------------------------
:: [1] SYSTEM PERFORMANCE AUDIT
:: ----------------------------------------------------------------------------
:AUDIT
cls
echo [*] Running System Performance Audit...
echo [%date% %time%] Executed System Performance Audit >> "%LOG%"
for /f %%D in ('powershell -NoProfile -Command "Get-Date -Format yyyyMMdd_HHmmss"') do set "STAMP=%%D"
set "REPORT=%REPORTDIR%\%COMPUTERNAME%_Performance_%STAMP%.txt"

echo ================================================== > "%REPORT%"
echo WINDOWS SYSTEM PERFORMANCE AUDIT - %COMPUTERNAME% >> "%REPORT%"
echo Audit Time: %date% %time% >> "%REPORT%"
echo ================================================== >> "%REPORT%"

echo [1/4] Gathering OS & Uptime info...
powershell -NoProfile -Command "$o=Get-CimInstance Win32_OperatingSystem; 'OS: '+$o.Caption; 'Last Boot: '+$o.LastBootUpTime; 'Uptime: '+((Get-Date)-$o.LastBootUpTime)" >> "%REPORT%" 2>&1
echo. >> "%REPORT%"

echo [2/4] Checking Disk Capacity...
powershell -NoProfile -Command "Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' | Select-Object DeviceID,VolumeName,@{N='SizeGB';E={[math]::Round($_.Size/1GB,2)}},@{N='FreeGB';E={[math]::Round($_.FreeSpace/1GB,2)}},@{N='FreePct';E={[math]::Round(100*$_.FreeSpace/$_.Size,2)}} | Format-Table -AutoSize" >> "%REPORT%" 2>&1

echo [3/4] Checking Memory & CPU...
powershell -NoProfile -Command "$o=Get-CimInstance Win32_OperatingSystem; $c=Get-CimInstance Win32_Processor | Select-Object -First 1; 'CPU: '+$c.Name+' (Load: '+$c.LoadPercentage+'%%)'; 'Total RAM (GB): '+[math]::Round($o.TotalVisibleMemorySize/1MB,2); 'Free RAM (GB): '+[math]::Round($o.FreePhysicalMemory/1MB,2)" >> "%REPORT%" 2>&1
echo. >> "%REPORT%"

echo [4/4] Listing Top 10 Memory-Consuming Processes...
powershell -NoProfile -Command "Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First 10 Name,Id,@{N='MemoryMB';E={[math]::Round($_.WorkingSet64/1MB,2)}} | Format-Table -AutoSize" >> "%REPORT%" 2>&1

echo.
echo [+] Audit saved to: %REPORT%
pause
goto MENU

:: ----------------------------------------------------------------------------
:: [2] LOCAL NETWORK & CONNECTED DEVICES SCAN
:: ----------------------------------------------------------------------------
:NETSCAN
cls
echo [*] Analyzing Admin Network Configuration & Scanning Connected Devices...
echo [%date% %time%] Executed Network Configuration & Device Discovery >> "%LOG%"
for /f %%D in ('powershell -NoProfile -Command "Get-Date -Format yyyyMMdd_HHmmss"') do set "STAMP=%%D"
set "NETREPORT=%REPORTDIR%\%COMPUTERNAME%_NetworkDevices_%STAMP%.txt"

powershell -NoProfile -ExecutionPolicy Bypass -File "%SCRIPTDIR%\NetScan.ps1" -ReportPath "%NETREPORT%"
echo.
pause
goto MENU

:: ----------------------------------------------------------------------------
:: [3] CRITICAL SERVICES & EVENT LOG ERRORS
:: ----------------------------------------------------------------------------
:SERVICES
cls
echo [*] Checking Critical Infrastructure Services & Recent System Errors...
echo [%date% %time%] Checked Services & System Event Errors >> "%LOG%"
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%SCRIPTDIR%\CheckServices.ps1"
echo.
pause
goto MENU

:: ----------------------------------------------------------------------------
:: [4] MASTER HTML DASHBOARD REPORT
:: ----------------------------------------------------------------------------
:HTMLREPORT
cls
echo [*] Compiling Master HTML Executive Dashboard Report...
echo [%date% %time%] Generated Master HTML Dashboard Report >> "%LOG%"
for /f %%D in ('powershell -NoProfile -Command "Get-Date -Format yyyyMMdd_HHmmss"') do set "STAMP=%%D"
set "HTML=%REPORTDIR%\%COMPUTERNAME%_AdminDashboard_%STAMP%.html"

powershell -NoProfile -ExecutionPolicy Bypass -File "%SCRIPTDIR%\BuildHtmlReport.ps1" -HtmlPath "%HTML%" -LogPath "%LOG%"
echo.
pause
goto MENU

:: ----------------------------------------------------------------------------
:: [5] REMOTE DEVICE ACTIONS
:: ----------------------------------------------------------------------------
:REMOTE
cls
echo ============================================================================
echo                        REMOTE DEVICE MANAGEMENT
echo ============================================================================
echo.
set /p "TARGET=Enter Target IP Address or Hostname (or 0 to go back): "
if "%TARGET%"=="0" goto MENU
if "%TARGET%"=="" goto REMOTE

:REMOTE_SUBMENU
cls
echo ============================================================================
echo   Target Device: %TARGET%
echo ============================================================================
echo.
echo   [1] Check Common Open Ports (RDP 3389, SMB 445, WinRM 5985, HTTP 80/443, SSH 22)
echo   [2] Query Remote Hardware, OS, Disk & Logged-In User (Requires Admin/WinRM)
echo   [3] Remotely Restart Target PC (Requires Admin Privileges)
echo   [4] Change Target Device
echo   [0] Back to Main Dashboard
echo.
set /p "RCHOICE=Select remote action [0-4]: "

if "%RCHOICE%"=="1" (
    echo [%date% %time%] Port scan run on %TARGET% >> "%LOG%"
    powershell -NoProfile -ExecutionPolicy Bypass -File "%SCRIPTDIR%\RemoteActions.ps1" -Target "%TARGET%" -Action "PortScan"
    pause
    goto REMOTE_SUBMENU
)
if "%RCHOICE%"=="2" (
    echo [%date% %time%] Queried remote specs on %TARGET% >> "%LOG%"
    powershell -NoProfile -ExecutionPolicy Bypass -File "%SCRIPTDIR%\RemoteActions.ps1" -Target "%TARGET%" -Action "Specs"
    pause
    goto REMOTE_SUBMENU
)
if "%RCHOICE%"=="3" (
    set /p "CONFIRM=Are you sure you want to RESTART %TARGET%? (Y/N): "
    if /i "%CONFIRM%"=="Y" (
        echo [%date% %time%] Initiated remote restart on %TARGET% >> "%LOG%"
        powershell -NoProfile -ExecutionPolicy Bypass -File "%SCRIPTDIR%\RemoteActions.ps1" -Target "%TARGET%" -Action "Restart"
    ) else (
        echo Restart cancelled.
    )
    pause
    goto REMOTE_SUBMENU
)
if "%RCHOICE%"=="4" goto REMOTE
if "%RCHOICE%"=="0" goto MENU
goto REMOTE_SUBMENU

:: ----------------------------------------------------------------------------
:: [6] & [7] VIEW LOG & OPEN FOLDER
:: ----------------------------------------------------------------------------
:VIEWLOG
cls
echo === ADMINISTRATOR OPERATIONS LOG ===
echo.
if exist "%LOG%" (
    type "%LOG%"
) else (
    echo No log entries found yet.
)
echo.
pause
goto MENU

:OPENFOLDER
start "" "%REPORTDIR%"
goto MENU

:EXIT
echo [%date% %time%] Dashboard closed by %USERNAME% >> "%LOG%"
endlocal
exit /b 0

:: ----------------------------------------------------------------------------
:: HELPER: GENERATE POWERSHELL MODULES
:: ----------------------------------------------------------------------------
:BUILD_PS_MODULES
:: 1. NetScan.ps1
(
echo param([string]$ReportPath^)
echo $ip = Get-NetIPAddress -AddressFamily IPv4 ^| Where-Object { $_.InterfaceAlias -notmatch 'Loopback' -and $_.IPAddress -notlike '169.254.*' } ^| Select-Object -First 1
echo Write-Host "Admin IP: $($ip.IPAddress) | Interface: $($ip.InterfaceAlias)" -ForegroundColor Cyan
echo $neighbors = Get-NetNeighbor -AddressFamily IPv4 ^| Where-Object { $_.State -in @('Reachable','Stale','Permanent'^) } ^| Select-Object IPAddress, LinkLayerAddress, State
echo $neighbors ^| Format-Table -AutoSize
echo $neighbors ^| Out-File -FilePath $ReportPath -Encoding UTF8
echo Write-Host "[+] Network report saved to: $ReportPath" -ForegroundColor Green
) > "%SCRIPTDIR%\NetScan.ps1"

:: 2. CheckServices.ps1
(
echo $svcs = @('Dnscache','Dhcp','LanmanServer','LanmanWorkstation','WinRM','EventLog','wuauserv'^)
echo Get-Service -Name $svcs -ErrorAction SilentlyContinue ^| Select-Object Name, DisplayName, Status ^| Format-Table -AutoSize
echo Write-Host "`n--- Recent System Errors (Last 24 Hours) ---" -ForegroundColor Yellow
echo Get-WinEvent -FilterHashtable @{LogName='System'; Level=2; StartTime=(Get-Date^).AddDays(-1^)} -MaxEvents 10 -ErrorAction SilentlyContinue ^| Select-Object TimeCreated, Id, ProviderName, Message ^| Format-Table -Wrap
) > "%SCRIPTDIR%\CheckServices.ps1"

:: 3. BuildHtmlReport.ps1
(
echo param([string]$HtmlPath, [string]$LogPath^)
echo $os = Get-CimInstance Win32_OperatingSystem
echo $cpu = Get-CimInstance Win32_Processor ^| Select-Object -First 1
echo $disks = Get-CimInstance Win32_LogicalDisk -Filter "DriveType=3" ^| Select-Object DeviceID, VolumeName, @{N='SizeGB';E={[math]::Round($_.Size/1GB,2^)}}, @{N='FreeGB';E={[math]::Round($_.FreeSpace/1GB,2^)}} ^| ConvertTo-Html -Fragment
echo $logs = if (Test-Path $LogPath^) { (Get-Content $LogPath -Tail 15^) -join "<br>" } else { "No logs yet." }
echo $html = "^<html^>^<head^>^<style^>body{font-family:Segoe UI,sans-serif;background:#111;color:#eee;padding:20px;}table{border-collapse:collapse;width:100%%;}th,td{border:1px solid #444;padding:8px;text-align:left;}th{background:#222;color:#0ff;}^</style^>^</head^>^<body^>"
echo $html += "^<h1^>System Admin Dashboard - $($env:COMPUTERNAME)^</h1^>"
echo $html += "^<p^>^<b^>OS:^</b^> $($os.Caption) ^| ^<b^>CPU:^</b^> $($cpu.Name)^</p^>"
echo $html += "^<h2^>Disk Storage^</h2^>$disks^<h2^>Recent Operations Log^</h2^>^<div style='background:#1c1c1c;padding:10px;border:1px solid #333;'^>$logs^</div^>^</body^>^</html^>"
echo $html ^| Out-File -FilePath $HtmlPath -Encoding UTF8
echo Start-Process $HtmlPath
echo Write-Host "[+] HTML Dashboard opened: $HtmlPath" -ForegroundColor Green
) > "%SCRIPTDIR%\BuildHtmlReport.ps1"

:: 4. RemoteActions.ps1
(
echo param([string]$Target, [string]$Action^)
echo if ($Action -eq 'PortScan'^) {
echo     foreach ($p in @(22,80,443,445,3389,5985^)^) {
echo         $res = Test-NetConnection -ComputerName $Target -Port $p -WarningAction SilentlyContinue
echo         Write-Host "Port $p : $($res.TcpTestSucceeded)"
echo     }
echo } elseif ($Action -eq 'Specs'^) {
echo     Invoke-Command -ComputerName $Target -ScriptBlock {
echo         $os = Get-CimInstance Win32_OperatingSystem
echo         [PSCustomObject]@{ Computer=$env:COMPUTERNAME; OS=$os.Caption; LastBoot=$os.LastBootUpTime; User=(Get-CimInstance Win32_ComputerSystem^).UserName }
echo     } ^| Format-List
echo } elseif ($Action -eq 'Restart'^) {
echo     Restart-Computer -ComputerName $Target -Force -Confirm:$false
echo     Write-Host "[+] Restart command sent to $Target" -ForegroundColor Green
echo }
) > "%SCRIPTDIR%\RemoteActions.ps1"
exit /b 0
