@echo off
echo ===================================================================================================================
echo Parses the Security Event Log for Event ID 4625 (Failed Logon) to detect password-spraying or brute-force attempts.
echo ===================================================================================================================
title Failed Logon Auditor (Event 4625)
echo Querying Security Logs for recent failed logon attempts...
wevtutil qe Security "/q:*[System[(EventID=4625)]]" /c:10 /rd:true /f:text | findstr /i "Account Name: Source Network Address: TimeCreated"
pause
