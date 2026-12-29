@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0setup.ps1" %*
set EXITCODE=%ERRORLEVEL%
echo.
if not "%EXITCODE%"=="0" (echo Setup failed, see the message above.) else (echo Setup finished.)
echo.
pause
exit /b %EXITCODE%
