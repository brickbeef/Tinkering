@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0install-super-bots.ps1" %*
set EXITCODE=%ERRORLEVEL%
echo.
if not "%EXITCODE%"=="0" (
  echo Install failed, see the message above and the log file.
  echo %LOCALAPPDATA%\alien-swarm-super-bots\setup.log
) else (
  echo Install finished.
)
echo.
pause
exit /b %EXITCODE%
