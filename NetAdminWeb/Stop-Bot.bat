@echo off
chcp 65001 >nul
title Stop NetAdmin Web Bot
echo Stopping NetAdmin Web bot...
powershell.exe -NoProfile -Command "Get-CimInstance Win32_Process | Where-Object { $_.Name -eq 'powershell.exe' -and $_.CommandLine -match 'NetAdminWeb.*bot\.ps1' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }"
echo Stopped.
