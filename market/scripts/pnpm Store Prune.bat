@echo off
setlocal EnableExtensions EnableDelayedExpansion
title Sibixel Scripts - pnpm Store Prune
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
:::PS::function Format-Size([long]$Bytes) {
:::PS::    if ($Bytes -ge 1GB) { return ('{0:N2} GB' -f ($Bytes / 1GB)) }
:::PS::    elseif ($Bytes -ge 1MB) { return ('{0:N2} MB' -f ($Bytes / 1MB)) }
:::PS::    elseif ($Bytes -ge 1KB) { return ('{0:N2} KB' -f ($Bytes / 1KB)) }
:::PS::    return "$Bytes Bytes"
:::PS::}
:::PS::Write-Host "=== SIBIXEL SCRIPTS: pnpm Store Prune ==="
:::PS::$pnpmCmd = Get-Command 'pnpm' -ErrorAction SilentlyContinue
:::PS::if (-not $pnpmCmd) {
:::PS::    Write-Host "SKIPPED: pnpm is not installed or not in PATH."
:::PS::    Write-Host "Space Recovered: Not measured"
:::PS::    exit 0
:::PS::}
:::PS::$storeDir = (& pnpm store path 2>$null | Out-String).Trim()
:::PS::[long]$before = 0
:::PS::if (-not [string]::IsNullOrWhiteSpace($storeDir) -and (Test-Path -LiteralPath $storeDir)) {
:::PS::    Write-Host "pnpm store path: $storeDir"
:::PS::    $before = (Get-ChildItem -LiteralPath $storeDir -File -Recurse -Force | Measure-Object -Property Length -Sum).Sum
:::PS::    if ($null -eq $before) { $before = 0 }
:::PS::}
:::PS::$out = & pnpm store prune 2>&1 | Out-String
:::PS::$ec = $LASTEXITCODE
:::PS::if (-not [string]::IsNullOrWhiteSpace($out)) { Write-Host $out.Trim() }
:::PS::[long]$after = 0
:::PS::if (-not [string]::IsNullOrWhiteSpace($storeDir) -and (Test-Path -LiteralPath $storeDir)) {
:::PS::    $after = (Get-ChildItem -LiteralPath $storeDir -File -Recurse -Force | Measure-Object -Property Length -Sum).Sum
:::PS::    if ($null -eq $after) { $after = 0 }
:::PS::}
:::PS::if ($before -gt 0 -or $after -gt 0) {
:::PS::    $recovered = [Math]::Max([long]0, $before - $after)
:::PS::    Write-Host "Space Recovered: $(Format-Size $recovered)"
:::PS::} else {
:::PS::    Write-Host "Space Recovered: Not measured"
:::PS::}
:::PS::if ($ec -eq 0) {
:::PS::    Write-Host "Status: SUCCESS"
:::PS::    Write-Host "Note: Future installations may need to download unreferenced packages again."
:::PS::} else {
:::PS::    Write-Host "Status: FAILED"
:::PS::    exit 1
:::PS::}
:::PS::exit 0
