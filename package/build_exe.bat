@echo off
cd /d "%~dp0"
echo Building SPart_Setup.exe with Windows IExpress...
iexpress /N SPart_Setup.SED
echo.
if exist SPart_Setup.exe (
    echo Done: SPart_Setup.exe created in this folder.
) else (
    echo Build did not produce SPart_Setup.exe - check the IExpress window for errors.
)
pause
