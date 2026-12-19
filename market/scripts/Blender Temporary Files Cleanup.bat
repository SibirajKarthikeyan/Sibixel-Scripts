@echo off
setlocal EnableExtensions EnableDelayedExpansion
title Sibixel Scripts - Blender Temporary Files Cleanup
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
:::PS::Write-Host "=== SIBIXEL SCRIPTS: Blender Temporary Files Cleanup ==="
:::PS::$running = Get-Process -Name 'blender' -ErrorAction SilentlyContinue
:::PS::if ($running) {
:::PS::    Write-Host "SKIPPED: blender.exe is currently running. Close Blender first."
:::PS::    Write-Host "Space Recovered: 0 Bytes"
:::PS::    exit 0
:::PS::}
:::PS::$tempRoot = if ($env:BLENDER_TEMP) { $env:BLENDER_TEMP } else { $env:TEMP }
:::PS::if (-not (Test-Path -LiteralPath $tempRoot)) {
:::PS::    Write-Host "SKIPPED: Blender temporary directory not found."
:::PS::    Write-Host "Space Recovered: 0 Bytes"
:::PS::    exit 0
:::PS::}
:::PS::Write-Host "Checking Blender-owned temp artifacts in: $tempRoot (.blend, recovery, bakes preserved)"
:::PS::$processed = 0; $removed = 0; $errors = 0; [long]$bytes = 0
:::PS::$items = Get-ChildItem -LiteralPath $tempRoot -Filter 'blender_*' -Force -ErrorAction SilentlyContinue | Where-Object {
:::PS::    -not ($_.Attributes -band [IO.FileAttributes]::ReparsePoint)
:::PS::}
:::PS::foreach ($it in $items) {
:::PS::    if ($it.PSIsContainer) {
:::PS::        $subFiles = Get-ChildItem -LiteralPath $it.FullName -File -Recurse -Force | Where-Object {
:::PS::            $_.Extension -notin @('.blend', '.blend1', '.blend2') -and $_.Name -notmatch 'quit\.blend|autosave'
:::PS::        }
:::PS::        foreach ($f in $subFiles) {
:::PS::            $processed++
:::PS::            $sz = $f.Length
:::PS::            try { Remove-Item -LiteralPath $f.FullName -Force -ErrorAction Stop; $removed++; $bytes += $sz } catch { $errors++ }
:::PS::        }
:::PS::    } else {
:::PS::        if ($it.Extension -notin @('.blend', '.blend1', '.blend2') -and $it.Name -notmatch 'quit\.blend|autosave|crash\.txt') {
:::PS::            $processed++
:::PS::            $sz = $it.Length
:::PS::            try { Remove-Item -LiteralPath $it.FullName -Force -ErrorAction Stop; $removed++; $bytes += $sz } catch { $errors++ }
:::PS::        }
:::PS::    }
:::PS::}
:::PS::Write-Host "Files Processed : $processed"
:::PS::Write-Host "Files Removed   : $removed"
:::PS::Write-Host "Locked / Errors : $errors"
:::PS::Write-Host "Space Recovered: $(Format-Size $bytes)"
:::PS::if ($processed -eq 0) { Write-Host "Status: NOTHING TO CLEAN" }
:::PS::elseif ($errors -gt 0 -and $removed -gt 0) { Write-Host "Status: PARTIAL SUCCESS" }
:::PS::elseif ($errors -gt 0 -and $removed -eq 0) { Write-Host "Status: FAILED"; exit 1 }
:::PS::else { Write-Host "Status: SUCCESS" }
:::PS::exit 0
