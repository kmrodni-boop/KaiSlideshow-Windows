@echo off
rem Double-clickable wrapper around install.ps1 that bypasses PowerShell's
rem default execution policy just for this one script (nothing is changed
rem system-wide).
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1" %*
pause
