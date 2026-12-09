@echo off
chcp 65001 >nul
title NetAdmin Web Bot
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0bot.ps1" %*
pause
