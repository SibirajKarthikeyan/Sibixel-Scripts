@echo off
setlocal EnableExtensions EnableDelayedExpansion
title Sibixel Scripts - Unreal Engine Derived Data Cache Cleanup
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
:::PS::function Test-SafeLocalPath([string]$p) {
:::PS::    if ([string]::IsNullOrWhiteSpace($p)) { return $false }
:::PS::    if ($p.StartsWith('\\')) { return $false }
:::PS::    $full = [IO.Path]::GetFullPath($p).TrimEnd('\')
:::PS::    if ($full -match '^[A-Za-z]:$' -or $full -eq $env:USERPROFILE.TrimEnd('\')) { return $false }
:::PS::    if (-not (Test-Path -LiteralPath $full)) { return $false }
:::PS::    $item = Get-Item -LiteralPath $full -Force
:::PS::    if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { return $false }
:::PS::    return $true
:::PS::}
:::PS::Write-Host "=== SIBIXEL SCRIPTS: Unreal Engine Local DDC Cleanup ==="
:::PS::$running = Get-Process -Name @('UnrealEditor', 'UE4Editor', 'ShaderCompileWorker') -ErrorAction SilentlyContinue
:::PS::if ($running) {
:::PS::    $names = ($running | Select-Object -ExpandProperty ProcessName -Unique) -join ', '
:::PS::    Write-Host "SKIPPED: Close Unreal Engine processes first: $names"
:::PS::    Write-Host "Space Recovered: 0 Bytes"
:::PS::    exit 0
:::PS::}
:::PS::$targets = @()
:::PS::$envDdc = [Environment]::GetEnvironmentVariable('UE-LocalDataCachePath')
:::PS::if ($envDdc) {
:::PS::    if ($envDdc.StartsWith('\\')) {
:::PS::        Write-Host "SKIPPED: UE-LocalDataCachePath points to a network/shared path ($envDdc)."
:::PS::        Write-Host "Space Recovered: 0 Bytes"
:::PS::        exit 0
:::PS::    }
:::PS::    if (Test-SafeLocalPath $envDdc) { $targets += $envDdc }
:::PS::}
:::PS::$defaultDdc = Join-Path $env:LOCALAPPDATA 'UnrealEngine\Common\DerivedDataCache'
:::PS::if (Test-SafeLocalPath $defaultDdc) { $targets += $defaultDdc }
:::PS::if ($targets.Count -eq 0) {
:::PS::    Write-Host "SKIPPED: No verified local Unreal Engine DerivedDataCache directory found."
:::PS::    Write-Host "Space Recovered: 0 Bytes"
:::PS::    exit 0
:::PS::}
:::PS::$targets = $targets | Select-Object -Unique
:::PS::$processed = 0; $removed = 0; $errors = 0; [long]$bytes = 0
:::PS::foreach ($dir in $targets) {
:::PS::    Write-Host "Target verified (Local DDC): $dir"
:::PS::    $files = Get-ChildItem -LiteralPath $dir -File -Recurse -Force | Where-Object { -not ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) }
:::PS::    foreach ($f in $files) {
:::PS::        $processed++
:::PS::        $sz = $f.Length
:::PS::        try { Remove-Item -LiteralPath $f.FullName -Force -ErrorAction Stop; $removed++; $bytes += $sz } catch { $errors++ }
:::PS::    }
:::PS::}
:::PS::Write-Host "Files Processed : $processed"
:::PS::Write-Host "Files Removed   : $removed"
:::PS::Write-Host "Locked / Errors : $errors"
:::PS::Write-Host "Space Recovered: $(Format-Size $bytes)"
:::PS::if ($processed -eq 0) { Write-Host "Status: NOTHING TO CLEAN" }
:::PS::elseif ($errors -gt 0 -and $removed -gt 0) { Write-Host "Status: PARTIAL SUCCESS" }
:::PS::elseif ($errors -gt 0 -and $removed -eq 0) { Write-Host "Status: FAILED"; exit 1 }
:::PS::else { Write-Host "Status: SUCCESS"; Write-Host "Warning: Future asset loading and shader compilation will take longer while DDC rebuilds." }
:::PS::exit 0
