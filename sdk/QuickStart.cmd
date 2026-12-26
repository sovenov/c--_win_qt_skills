@echo off
setlocal
pushd "%~dp0.." || exit /b 1
set "OUT=.local\first-%RANDOM%-%RANDOM%"
call sdk\Build.cmd -Example style-lab -SingleExe -Software -Output "%OUT%"
if errorlevel 1 (
  echo Build failed. Use sdk\Doctor.cmd to check your environment.
  pause
  popd
  exit /b 1
)
echo Built %OUT%\app\style-lab.exe
"%OUT%\app\style-lab.exe"
popd
