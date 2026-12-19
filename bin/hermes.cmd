@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Hermes-Entry.ps1" %*
exit /b %errorlevel%
