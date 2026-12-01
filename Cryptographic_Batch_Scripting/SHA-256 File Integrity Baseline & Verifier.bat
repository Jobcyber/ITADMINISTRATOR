@echo off
echo =========================================================================================================
echo Generates cryptographic hashes for a critical folder and alerts if any file has been altered or injected.
echo =========================================================================================================
title File Integrity Monitor (FIM)
set /p TARGET_DIR="Enter directory path to monitor: "
if not exist "baseline.txt" (
    echo Creating baseline hashes...
    for %%f in ("%TARGET_DIR%\*.*") do certutil -hashfile "%%f" SHA256 | findstr /v "hash" >> baseline.txt
    echo Baseline saved. Run script again to verify integrity.
) else (
    echo Verifying current files against baseline...
    for %%f in ("%TARGET_DIR%\*.*") do certutil -hashfile "%%f" SHA256 | findstr /v "hash" >> current.txt
    fc baseline.txt current.txt > nul
    if errorlevel 1 (echo [CRITICAL] File tampering detected!) else (echo [OK] All files match baseline.)
    del current.txt
)
pause
