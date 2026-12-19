@echo off
setlocal EnableExtensions

echo ==================================================
echo   Sibixel Scripts - Windows Hibernation Enable
echo ==================================================
echo.
echo This script enables Windows Hibernation using the
echo built-in Windows powercfg utility.
echo.

net session >nul 2>&1
if %errorlevel% neq 0 (
    echo [ERROR] Administrator privileges are required to change Windows Hibernation settings.
    echo Please run Sibixel Scripts or this script as Administrator and try again.
    exit /b 1
)

set /p "CONFIRM=Are you sure you want to enable Windows Hibernation? (Y/N): "
if /i not "%CONFIRM%"=="Y" (
    echo Operation cancelled by user.
    exit /b 0
)

echo.
echo Enabling Windows Hibernation...
powercfg /hibernate on
if %errorlevel% neq 0 (
    echo [FAILED] Could not enable Windows Hibernation. Exit code: %errorlevel%
    exit /b %errorlevel%
)

echo [SUCCESS] Windows Hibernation has been enabled.
exit /b 0
