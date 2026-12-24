@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0build-workshop-vpk.ps1" %*
set EXITCODE=%ERRORLEVEL%
echo.
if not "%EXITCODE%"=="0" (
  echo Workshop pack failed, see the message above and the log file.
  echo %LOCALAPPDATA%\alien-swarm-super-bots\setup.log
) else (
  echo Workshop pack finished.
)
echo.
pause
exit /b %EXITCODE%
