@echo off
setlocal enabledelayedexpansion
title SHA-256 File Integrity Monitor & Security Dashboard
color 0B

:: ============================================================================
:: CONFIGURATION & STORAGE PATHS
:: ============================================================================
set "WORK_DIR=%~dp0FIM_System"
set "BASELINE_DB=%WORK_DIR%\baseline.db"
set "META_DB=%WORK_DIR%\baseline.meta"
set "SIG_FILE=%WORK_DIR%\baseline.sig"
set "QUARANTINE_DIR=%WORK_DIR%\QUARANTINE"
set "LOG_FILE=%WORK_DIR%\audit_events.log"
set "HTML_REPORT=%~dp0FIM_Security_Dashboard.html"

if not exist "%WORK_DIR%" mkdir "%WORK_DIR%"
if not exist "%QUARANTINE_DIR%" mkdir "%QUARANTINE_DIR%"

:: Default target directory (can be changed inside the dashboard)
set "TARGET_DIR=%USERPROFILE%\Documents"

:MAIN_MENU
cls
call :GET_STATS
echo ================================================================================
echo         SHA-256 FILE INTEGRITY MONITOR (FIM) - COMMAND DASHBOARD
echo ================================================================================
echo   TARGET DIRECTORY : %TARGET_DIR%
echo   BASELINE STATUS  : %BASE_STATUS%
echo   BASELINE HASH    : %BASE_SIG_SHORT%
echo   TRACKED FILES    : %TRACKED_COUNT%   ^|   QUARANTINED ITEMS : %QUAR_COUNT%
echo   LAST AUDIT TIME  : %LAST_SCAN%
echo ================================================================================
echo.
echo   [1] Set / Change Monitored Directory
echo   [2] Generate New Signed SHA-256 Baseline (Recursive)
echo   [3] Run Full Integrity Verification Scan
echo   [4] Run Scan + Auto-Quarantine Tampered / Injected Files
echo   [5] Generate Visual HTML Dashboard Report
echo   [6] View Security Audit Log
echo   [7] Exit
echo.
echo ================================================================================
set /p "CHOICE=Select an option [1-7]: "

if "%CHOICE%"=="1" goto SET_DIR
if "%CHOICE%"=="2" goto CREATE_BASELINE
if "%CHOICE%"=="3" set "AUTO_QUAR=0" & goto VERIFY_INTEGRITY
if "%CHOICE%"=="4" set "AUTO_QUAR=1" & goto VERIFY_INTEGRITY
if "%CHOICE%"=="5" goto GENERATE_HTML
if "%CHOICE%"=="6" goto VIEW_LOG
if "%CHOICE%"=="7" exit /b
goto MAIN_MENU

:: ============================================================================
:: [1] CHANGE TARGET DIRECTORY
:: ============================================================================
:SET_DIR
cls
echo === SET MONITORED DIRECTORY ===
set /p "NEW_DIR=Enter or drag-and-drop folder path: "
set "NEW_DIR=%NEW_DIR:"=%"
if exist "%NEW_DIR%\" (
    set "TARGET_DIR=%NEW_DIR%"
    echo [%DATE% %TIME%] Target directory changed to "%TARGET_DIR%" >> "%LOG_FILE%"
    echo [OK] Target updated.
) else (
    color 0C
    echo [ERROR] Directory does not exist!
    timeout /t 2 >nul
    color 0B
)
goto MAIN_MENU

:: ============================================================================
:: [2] CREATE TAMPER-EVIDENT BASELINE
:: ============================================================================
:CREATE_BASELINE
cls
color 0E
echo ================================================================================
echo   GENERATING RECURSIVE SHA-256 BASELINE...
echo ================================================================================
echo Scanning: "%TARGET_DIR%"
echo.

:: Unlock existing baseline files if present
attrib -r -s -h "%BASELINE_DB%" 2>nul
attrib -r -s -h "%SIG_FILE%" 2>nul
if exist "%BASELINE_DB%" del /f /q "%BASELINE_DB%"
if exist "%SIG_FILE%" del /f /q "%SIG_FILE%"

set /a COUNT=0
for /r "%TARGET_DIR%" %%F in (*) do (
    set "FILE_PATH=%%F"
    set "HASH="
    for /f "skip=1 delims=" %%H in ('certutil -hashfile "%%F" SHA256 2^>nul ^| findstr /v "CertUtil"') do (
        if not defined HASH set "HASH=%%H"
    )
    set "HASH=!HASH: =!"
    if defined HASH (
        echo !HASH!^|!FILE_PATH!>> "%BASELINE_DB%"
        set /a COUNT+=1
        echo [INDEXED] %%~nxF
    )
)

:: Compute self-integrity signature of the baseline database
set "DB_SIG="
for /f "skip=1 delims=" %%S in ('certutil -hashfile "%BASELINE_DB%" SHA256 2^>nul ^| findstr /v "CertUtil"') do (
    if not defined DB_SIG set "DB_SIG=%%S"
)
set "DB_SIG=!DB_SIG: =!"
echo !DB_SIG!> "%SIG_FILE%"
echo %DATE% %TIME% (%COUNT% files)> "%META_DB%"

:: Harden baseline files with Read-Only, System, and Hidden attributes
attrib +r +s +h "%BASELINE_DB%"
attrib +r +s +h "%SIG_FILE%"

echo [%DATE% %TIME%] Baseline created for "%TARGET_DIR%" (%COUNT% files). Sig: !DB_SIG! >> "%LOG_FILE%"
color 0A
echo.
echo [SUCCESS] Baseline locked for %COUNT% files.
echo Baseline Signature: !DB_SIG!
pause
color 0B
goto MAIN_MENU

:: ============================================================================
:: [3 & 4] VERIFY INTEGRITY & OPTIONAL QUARANTINE
:: ============================================================================
:VERIFY_INTEGRITY
cls
if not exist "%BASELINE_DB%" (
    color 0C
    echo [ERROR] No baseline found! Please generate a baseline first [Option 2].
    pause
    color 0B
    goto MAIN_MENU
)

echo ================================================================================
echo   STEP 1: VERIFYING BASELINE DATABASE INTEGRITY...
echo ================================================================================
set "CURR_DB_SIG="
for /f "skip=1 delims=" %%S in ('certutil -hashfile "%BASELINE_DB%" SHA256 2^>nul ^| findstr /v "CertUtil"') do (
    if not defined CURR_DB_SIG set "CURR_DB_SIG=%%S"
)
set "CURR_DB_SIG=!CURR_DB_SIG: =!"
set /p SAVED_DB_SIG=<"%SIG_FILE%"

if /i not "!CURR_DB_SIG!"=="!SAVED_DB_SIG!" (
    color 0C
    echo [CRITICAL ALERT] BASELINE DATABASE HAS BEEN TAMPERED WITH!
    echo Expected Sig : !SAVED_DB_SIG!
    echo Current Sig  : !CURR_DB_SIG!
    echo [%DATE% %TIME%] CRITICAL: Baseline database tampering detected! >> "%LOG_FILE%"
    pause
    color 0B
    goto MAIN_MENU
)
echo [OK] Baseline signature verified intact.
echo.
echo ================================================================================
echo   STEP 2: AUDITING FILES AGAINST BASELINE...
echo ================================================================================

set /a OK_CNT=0
set /a MOD_CNT=0
set /a DEL_CNT=0
set /a NEW_CNT=0
set "TEMP_CURRENT=%WORK_DIR%\current_scan.tmp"
if exist "%TEMP_CURRENT%" del /f /q "%TEMP_CURRENT%"

:: Check all files in baseline (Detect OK, MODIFIED, DELETED)
for /f "usebackq tokens=1,2 delims=|" %%A in ("%BASELINE_DB%") do (
    set "EXP_HASH=%%A"
    set "F_PATH=%%B"

    if not exist "!F_PATH!" (
        set /a DEL_CNT+=1
        echo [DELETED]  !F_PATH!
        echo [%DATE% %TIME%] DELETED: !F_PATH! >> "%LOG_FILE%"
    ) else (
        set "ACT_HASH="
        for /f "skip=1 delims=" %%H in ('certutil -hashfile "!F_PATH!" SHA256 2^>nul ^| findstr /v "CertUtil"') do (
            if not defined ACT_HASH set "ACT_HASH=%%H"
        )
        set "ACT_HASH=!ACT_HASH: =!"
        if /i "!EXP_HASH!"=="!ACT_HASH!" (
            set /a OK_CNT+=1
        ) else (
            set /a MOD_CNT+=1
            echo [MODIFIED] !F_PATH!
            echo            Expected: !EXP_HASH!
            echo            Actual  : !ACT_HASH!
            echo [%DATE% %TIME%] MODIFIED: !F_PATH! >> "%LOG_FILE%"
            if "%AUTO_QUAR%"=="1" call :QUARANTINE_FILE "!F_PATH!"
        )
    )
)

:: Detect new/untracked injected files
for /r "%TARGET_DIR%" %%F in (*) do (
    findstr /i /c:"|%%F" "%BASELINE_DB%" >nul
    if errorlevel 1 (
        set /a NEW_CNT+=1
        echo [INJECTED] %%F
        echo [%DATE% %TIME%] UNTRACKED FILE: %%F >> "%LOG_FILE%"
        if "%AUTO_QUAR%"=="1" call :QUARANTINE_FILE "%%F"
    )
)

echo.
echo ================================================================================
echo   AUDIT SUMMARY
echo ================================================================================
echo   [OK] Verified Intact : %OK_CNT%
echo   [!]  Modified Files  : %MOD_CNT%
echo   [X]  Deleted Files   : %DEL_CNT%
echo   [+]  Untracked Files : %NEW_CNT%
echo ================================================================================

set /a TOTAL_ALERTS=%MOD_CNT%+%DEL_CNT%+%NEW_CNT%
if %TOTAL_ALERTS% gtr 0 (
    color 0C
    echo [STATUS: COMPROMISED] %TOTAL_ALERTS% integrity violation(s) detected!
) else (
    color 0A
    echo [STATUS: SECURE] 100%% of monitored files match baseline.
)
pause
color 0B
goto MAIN_MENU

:: ============================================================================
:: QUARANTINE SUBROUTINE
:: ============================================================================
:QUARANTINE_FILE
set "Q_SRC=%~1"
set "Q_NAME=%~nx1_%RANDOM%.quar"
move /y "%Q_SRC%" "%QUARANTINE_DIR%\%Q_NAME%" >nul 2>&1
if not errorlevel 1 (
    echo            -> [QUARANTINED] Isolated to %QUARANTINE_DIR%\%Q_NAME%
    echo [%DATE% %TIME%] QUARANTINED: %Q_SRC% -> %Q_NAME% >> "%LOG_FILE%"
)
exit /b

:: ============================================================================
:: [5] GENERATE HTML DASHBOARD REPORT
:: ============================================================================
:GENERATE_HTML
call :GET_STATS
(
echo ^<!DOCTYPE html^>
echo ^<html^>^<head^>^<title^>FIM Security Dashboard^</title^>
echo ^<style^>
echo body { font-family: Segoe UI, sans-serif; background: #0f172a; color: #e2e8f0; padding: 30px; }
echo h1 { color: #38bdf8; border-bottom: 2px solid #1e293b; padding-bottom: 10px; }
echo .grid { display: flex; gap: 20px; margin: 20px 0; }
echo .card { background: #1e293b; padding: 20px; border-radius: 8px; flex: 1; border-left: 4px solid #38bdf8; }
echo .card h3 { margin: 0; font-size: 14px; color: #94a3b8; }
echo .card p { font-size: 24px; font-weight: bold; margin: 10px 0 0; }
echo pre { background: #020617; padding: 15px; border-radius: 8px; overflow-x: auto; color: #a7f3d0; }
echo ^</style^>^</head^>^<body^>
echo ^<h1^>SHA-256 File Integrity Monitor - Executive Dashboard^</h1^>
echo ^<p^>Generated: %DATE% %TIME% ^| Target: %TARGET_DIR%^</p^>
echo ^<div class="grid"^>
echo   ^<div class="card"^>^<h3^>BASELINE STATUS^</h3^>^<p^>%BASE_STATUS%^</p^>^</div^>
echo   ^<div class="card"^>^<h3^>TRACKED FILES^</h3^>^<p^>%TRACKED_COUNT%^</p^>^</div^>
echo   ^<div class="card"^>^<h3^>QUARANTINED FILES^</h3^>^<p^>%QUAR_COUNT%^</p^>^</div^>
echo ^</div^>
echo ^<h2^>Recent Security Audit Events^</h2^>
echo ^<pre^>
if exist "%LOG_FILE%" type "%LOG_FILE%"
echo ^</pre^>^<h2^>Baseline Hash Registry^</h2^>^<pre^>
if exist "%BASELINE_DB%" type "%BASELINE_DB%"
echo ^</pre^>^</body^>^</html^>
) > "%HTML_REPORT%"
echo [OK] HTML Dashboard exported to: "%HTML_REPORT%"
start "" "%HTML_REPORT%"
pause
goto MAIN_MENU
:: ============================================================================
:: [6] VIEW AUDIT LOG
:: ============================================================================
:VIEW_LOG
cls
echo === SECURITY AUDIT LOG ===
if exist "%LOG_FILE%" (type "%LOG_FILE%") else (echo No events recorded yet.)
echo.
pause
goto MAIN_MENU
:: ============================================================================
:: HELPER: REFRESH DASHBOARD METRICS
:: ============================================================================
:GET_STATS
set "BASE_STATUS=NOT INITIALIZED"
set "BASE_SIG_SHORT=N/A"
set "TRACKED_COUNT=0"
set "LAST_SCAN=Never"
set "QUAR_COUNT=0"
if exist "%BASELINE_DB%" (
set "BASE_STATUS=ACTIVE & LOCKED"
for /f %%C in ('find /c /v "" ^< "%BASELINE_DB%"') do set "TRACKED_COUNT=%%C"
)
if exist "%SIG_FILE%" (
set /p FULL_SIG=<"%SIG_FILE%"
set "BASE_SIG_SHORT=!FULL_SIG:~0,16!..."
)
if exist "%META_DB%" set /p LAST_SCAN=<"%META_DB%"
for /f %%Q in ('dir /b "%QUARANTINE_DIR%*" 2^>nul ^| find /c /v ""') do set "QUAR_COUNT=%%Q"
exit /b