@echo off
chcp 65001 >nul
echo.
echo  SPart LISP uninstaller for GstarCAD Mechanical
echo  ------------------------------------------------
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0uninstall.ps1"
echo.
pause
