@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Tools\Occupied.ps1" -Action Editor %*
pause
