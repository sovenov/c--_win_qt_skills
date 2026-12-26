@echo off
setlocal
set "PSModulePath="
rem For a trusted local checkout only. Group policy has priority.
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0Setup.ps1" %*
exit /b %errorlevel%
