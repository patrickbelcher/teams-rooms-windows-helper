@echo off
rem RUN - starts the MTR Helper menu (MTR-Helper-Menu.ps1, in this folder).
rem Asks for administrator rights if it does not have them.
setlocal

fltmc >nul 2>&1 && goto :run
echo Requesting administrator rights...
powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
exit /b

:run
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0MTR-Helper-Menu.ps1"
endlocal
