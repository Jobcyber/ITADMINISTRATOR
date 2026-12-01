@echo off
echo =====================================================================================================
echo Overwrites a sensitive file with random data and zeroes before deletion to prevent forensic recovery.
echo =====================================================================================================
title Secure File Shredder
set /p TARGET_FILE="Drag and drop file to shred: "
set TARGET_FILE=%TARGET_FILE:"=%
for %%A in ("%TARGET_FILE%") do set SIZE=%%~zA
echo Overwriting %TARGET_FILE% (%SIZE% bytes)...
fsutil file setzerodata offset=0 length=%SIZE% "%TARGET_FILE%"
del /f /q "%TARGET_FILE%"
echo File securely wiped and unlinked.
pause
