@echo off
rem SETUP - run this from the USB.
rem Copies the "MTR Helper" and "MTR Backgrounds" folders to the desktop, then starts the helper.
rem After that the USB is not needed: use Desktop\MTR Helper\Run-MTR-Helper.cmd.
setlocal
set "DESK=%USERPROFILE%\Desktop"

echo Copying to %DESK% ...
xcopy "%~dp0MTR Helper" "%DESK%\MTR Helper\" /E /Y /I /Q >nul || goto :copyfail
xcopy "%~dp0MTR Backgrounds" "%DESK%\MTR Backgrounds\" /E /Y /I /Q >nul || goto :copyfail

call "%DESK%\MTR Helper\Run-MTR-Helper.cmd"
goto :end

:copyfail
echo Copy failed. Check the USB layout and that the desktop is writable.
pause

:end
endlocal
