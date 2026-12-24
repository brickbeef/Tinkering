@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0configure-coop-bots.ps1" %*
set EXITCODE=%ERRORLEVEL%
echo.
if not "%EXITCODE%"=="0" (
  echo Configure failed, see the message above and the log file.
  echo %LOCALAPPDATA%\prbf2-coop\setup.log
) else (
  echo Configure finished.
)
echo.
pause
exit /b %EXITCODE%
