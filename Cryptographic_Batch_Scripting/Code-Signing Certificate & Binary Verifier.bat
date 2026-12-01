@echo off
echo ===============================================================================================
echo Verifies the digital signature of software binaries (such as hardware wallet firmware updaters 
echo 				or node clients) before execution.
echo ===============================================================================================
title Binary Digital Signature Verifier
set /p BIN_PATH="Drag and drop executable (.exe/.msi) to verify: "
set BIN_PATH=%BIN_PATH:"=%
signtool verify /pa /v "%BIN_PATH%" 2>nul
if errorlevel 1 (
    powershell -command "Get-AuthenticodeSignature '%BIN_PATH%' | Format-List Status, SignerCertificate"
)
pause
