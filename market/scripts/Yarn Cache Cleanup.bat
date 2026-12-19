@echo off
setlocal EnableExtensions EnableDelayedExpansion
title Sibixel Scripts - Yarn Cache Cleanup
cd /d "%~dp0"

net session >nul 2>&1
if %errorlevel% neq 0 (
    powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath '%~f0' -Verb RunAs" 2>nul
    exit /b 0
)

call :RUN_PS_WORKER
echo.
echo Press any key to exit...
pause >nul
exit /b %PS_ERR%

:RUN_PS_WORKER
set "TEMP_PS1=%TEMP%\Sibixel_Worker_%RANDOM%_%RANDOM%.ps1"
(for /f "tokens=1,* delims=:" %%A in ('findstr /b ":::PS::" "%~f0"') do @echo(%%B) > "%TEMP_PS1%"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%TEMP_PS1%"
set "PS_ERR=%errorlevel%"
if exist "%TEMP_PS1%" del /f /q "%TEMP_PS1%" >nul 2>&1
exit /b %PS_ERR%

:::PS::$ErrorActionPreference = 'SilentlyContinue'
:::PS::Write-Host "=== SIBIXEL SCRIPTS: Yarn Cache Cleanup ==="
:::PS::$yarnCmd = Get-Command 'yarn' -ErrorAction SilentlyContinue
:::PS::if (-not $yarnCmd) {
:::PS::    Write-Host "SKIPPED: Yarn is not installed or not in PATH."
:::PS::    Write-Host "Space Recovered: Not measured"
:::PS::    exit 0
:::PS::}
:::PS::$ver = (& yarn --version 2>$null | Out-String).Trim()
:::PS::if (-not [string]::IsNullOrWhiteSpace($ver)) { Write-Host "Detected Yarn version: $ver" }
:::PS::$out = & yarn cache clean 2>&1 | Out-String
:::PS::$ec = $LASTEXITCODE
:::PS::if (-not [string]::IsNullOrWhiteSpace($out)) { Write-Host $out.Trim() }
:::PS::Write-Host "Space Recovered: Not measured"
:::PS::if ($ec -eq 0) { Write-Host "Status: SUCCESS" } else { Write-Host "Status: FAILED"; exit 1 }
:::PS::exit 0
