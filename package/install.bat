@echo off
chcp 65001 >nul
echo.
echo  SPart LISP installer for GstarCAD Mechanical
echo  ----------------------------------------------
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1"
echo.
pause
