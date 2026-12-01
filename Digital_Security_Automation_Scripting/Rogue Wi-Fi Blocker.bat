@echo off
echo ======================================================================================================================
echo 	Forces the wireless adapter to only connect to a specific, trusted SSID and denies all other surrounding networks.
echo ======================================================================================================================
title Wi-Fi Whitelist Enforcer
set /p TRUSTED_SSID="Enter exact Trusted Wi-Fi SSID: "
netsh wlan add filter permission=allow ssid="%TRUSTED_SSID%" networktype=infrastructure
netsh wlan add filter permission=denyall networktype=infrastructure
echo Wi-Fi locked exclusively to "%TRUSTED_SSID%".
pause
