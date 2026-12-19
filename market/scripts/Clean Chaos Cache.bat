@echo off
setlocal EnableExtensions EnableDelayedExpansion
title Sibixel Scripts - Clean Chaos Cache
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
:::PS::Write-Host "=== SIBIXEL SCRIPTS: Clean Chaos Cache (V-Ray Asset Cache Only) ==="
:::PS::$customVray = $env:VRAY_ASSETS_CACHE_PATH
:::PS::if (-not [string]::IsNullOrWhiteSpace($customVray)) {
:::PS::    Write-Host "Note: Custom VRAY_ASSETS_CACHE_PATH detected ($customVray) and left untouched for safety."
:::PS::}
:::PS::$hostProcs = @('vray', '3dsmax', 'maya', 'Cinema 4D', 'sketchup', 'rhino')
:::PS::$running = Get-Process -Name $hostProcs -ErrorAction SilentlyContinue
:::PS::if ($running) {
:::PS::    $names = ($running | Select-Object -ExpandProperty ProcessName -Unique) -join ', '
:::PS::    Write-Host "SKIPPED: V-Ray or host application is currently running ($names)."
:::PS::    Write-Host "Space Recovered: 0 Bytes"
:::PS::    exit 0
:::PS::}
:::PS::$tempRoot = [IO.Path]::GetFullPath($env:TEMP).TrimEnd('\')
:::PS::$target = [IO.Path]::GetFullPath((Join-Path $tempRoot 'vray_assets_cache')).TrimEnd('\')
:::PS::$parent = [IO.Path]::GetDirectoryName($target).TrimEnd('\')
:::PS::$leaf = [IO.Path]::GetFileName($target)
:::PS::if ($parent -ne $tempRoot -or $leaf -ne 'vray_assets_cache' -or -not (Test-Path -LiteralPath $target)) {
:::PS::    Write-Host "Default V-Ray asset cache not found at: $target"
:::PS::    Write-Host "Space Recovered: 0 Bytes"
:::PS::    Write-Host "Status: NOTHING TO CLEAN"
:::PS::    exit 0
:::PS::}
:::PS::$item = Get-Item -LiteralPath $target -Force
:::PS::if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
:::PS::    Write-Host "SKIPPED: Target is a reparse point/junction and was rejected for safety."
:::PS::    Write-Host "Space Recovered: 0 Bytes"
:::PS::    exit 0
:::PS::}
:::PS::$processed = 0; $removed = 0; $errors = 0; [long]$bytes = 0
:::PS::$files = Get-ChildItem -LiteralPath $target -File -Recurse -Force | Where-Object { -not ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) }
:::PS::foreach ($f in $files) {
:::PS::    $processed++
:::PS::    $sz = $f.Length
:::PS::    try { Remove-Item -LiteralPath $f.FullName -Force -ErrorAction Stop; $removed++; $bytes += $sz } catch { $errors++ }
:::PS::}
:::PS::Write-Host "Files Processed : $processed"
:::PS::Write-Host "Files Removed   : $removed"
:::PS::Write-Host "Locked / Errors : $errors"
:::PS::Write-Host "Space Recovered: $(Format-Size $bytes)"
:::PS::if ($processed -eq 0 -or ($removed -eq 0 -and $errors -eq 0)) { Write-Host "Status: NOTHING TO CLEAN" }
:::PS::elseif ($errors -gt 0 -and $removed -gt 0) { Write-Host "Status: PARTIAL SUCCESS" }
:::PS::elseif ($errors -gt 0 -and $removed -eq 0) { Write-Host "Status: FAILED"; exit 1 }
:::PS::else { Write-Host "Status: SUCCESS" }
:::PS::exit 0
