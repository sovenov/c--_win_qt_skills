@echo off
setlocal
set "PSModulePath="
set "PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
"%PS%" -NoProfile -Command "Get-ExecutionPolicy -List"
"%PS%" -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0..\skills\cpp-qt-windows-development\scripts\Check-Environment.ps1" -SdkRoot "%~dp0." %*
exit /b %errorlevel%
