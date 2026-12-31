@echo off
title Aherin Systems - Local AI Deployment
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Install-AherinLocalAI.ps1" %*
pause
