@echo off
setlocal EnableExtensions

echo ==================================================
echo   Sibixel Scripts - Windows Hibernation Disable
echo ==================================================
echo.
echo This script disables Windows Hibernation using the
echo built-in Windows powercfg utility.
echo.
echo [WARNING] Disabling Windows Hibernation will:
echo   - Remove the hiberfil.sys hibernation file.
echo   - Make Windows Fast Startup unavailable.
echo.

net session >nul 2>&1
if %errorlevel% neq 0 (
    echo [ERROR] Administrator privileges are required to change Windows Hibernation settings.
    echo Please run Sibixel Scripts or this script as Administrator and try again.
    exit /b 1
)

set /p "CONFIRM=Are you sure you want to change this Windows power-management setting and disable Hibernation? (Y/N): "
if /i not "%CONFIRM%"=="Y" (
    echo Operation cancelled by user.
    exit /b 0
)

echo.
echo Disabling Windows Hibernation...
powercfg /hibernate off
if %errorlevel% neq 0 (
    echo [FAILED] Could not disable Windows Hibernation. Exit code: %errorlevel%
    exit /b %errorlevel%
)

echo [SUCCESS] Windows Hibernation has been disabled.
exit /b 0
