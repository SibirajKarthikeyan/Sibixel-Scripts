@echo off
setlocal EnableExtensions EnableDelayedExpansion
title Sibixel Scripts - NuGet Temporary Cache Cleanup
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
:::PS::Write-Host "=== SIBIXEL SCRIPTS: NuGet Temporary Cache Cleanup ==="
:::PS::$useDotnet = $null -ne (Get-Command 'dotnet' -ErrorAction SilentlyContinue)
:::PS::$useNuget = $null -ne (Get-Command 'nuget' -ErrorAction SilentlyContinue)
:::PS::if (-not $useDotnet -and -not $useNuget) {
:::PS::    Write-Host "SKIPPED: Neither dotnet SDK nor nuget.exe is installed in PATH."
:::PS::    Write-Host "Space Recovered: Not measured"
:::PS::    exit 0
:::PS::}
:::PS::$ok = $true
:::PS::if ($useDotnet) {
:::PS::    Write-Host "Clearing NuGet http-cache via dotnet CLI..."
:::PS::    $o1 = & dotnet nuget locals http-cache --clear 2>&1 | Out-String
:::PS::    if ($LASTEXITCODE -ne 0) { $ok = $false }
:::PS::    if (-not [string]::IsNullOrWhiteSpace($o1)) { Write-Host $o1.Trim() }
:::PS::    Write-Host "Clearing NuGet temp cache via dotnet CLI..."
:::PS::    $o2 = & dotnet nuget locals temp --clear 2>&1 | Out-String
:::PS::    if ($LASTEXITCODE -ne 0) { $ok = $false }
:::PS::    if (-not [string]::IsNullOrWhiteSpace($o2)) { Write-Host $o2.Trim() }
:::PS::} else {
:::PS::    Write-Host "Clearing NuGet http-cache via nuget.exe..."
:::PS::    $o1 = & nuget locals http-cache -clear 2>&1 | Out-String
:::PS::    if ($LASTEXITCODE -ne 0) { $ok = $false }
:::PS::    if (-not [string]::IsNullOrWhiteSpace($o1)) { Write-Host $o1.Trim() }
:::PS::    Write-Host "Clearing NuGet temp cache via nuget.exe..."
:::PS::    $o2 = & nuget locals temp -clear 2>&1 | Out-String
:::PS::    if ($LASTEXITCODE -ne 0) { $ok = $false }
:::PS::    if (-not [string]::IsNullOrWhiteSpace($o2)) { Write-Host $o2.Trim() }
:::PS::}
:::PS::Write-Host "Space Recovered: Not measured"
:::PS::if ($ok) { Write-Host "Status: SUCCESS" } else { Write-Host "Status: FAILED"; exit 1 }
:::PS::exit 0
