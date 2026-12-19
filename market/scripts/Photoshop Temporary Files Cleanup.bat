@echo off
setlocal EnableExtensions EnableDelayedExpansion
title Sibixel Scripts - Photoshop Temporary Files Cleanup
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
:::PS::Write-Host "=== SIBIXEL SCRIPTS: Photoshop Temporary Files Cleanup ==="
:::PS::$running = Get-Process -Name 'Photoshop' -ErrorAction SilentlyContinue
:::PS::if ($running) {
:::PS::    Write-Host "SKIPPED: Photoshop.exe is currently running. Close Photoshop first."
:::PS::    Write-Host "Space Recovered: 0 Bytes"
:::PS::    exit 0
:::PS::}
:::PS::$cutoff = (Get-Date).AddHours(-24)
:::PS::$roots = @($env:TEMP)
:::PS::$drives = Get-PSDrive -PSProvider FileSystem | Where-Object { $_.Root -match '^[A-Za-z]:\\$' -and (Test-Path $_.Root) }
:::PS::foreach ($d in $drives) { $roots += $d.Root }
:::PS::$roots = $roots | Select-Object -Unique
:::PS::$processed = 0; $removed = 0; $errors = 0; [long]$bytes = 0
:::PS::foreach ($r in $roots) {
:::PS::    Write-Host "Checking root: $r (pattern: Photoshop Temp*, older than 24h)"
:::PS::    $files = Get-ChildItem -LiteralPath $r -Filter 'Photoshop Temp*' -File -Force -ErrorAction SilentlyContinue | Where-Object {
:::PS::        -not ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) -and $_.LastWriteTime -lt $cutoff
:::PS::    }
:::PS::    foreach ($f in $files) {
:::PS::        $processed++
:::PS::        $sz = $f.Length
:::PS::        try {
:::PS::            Remove-Item -LiteralPath $f.FullName -Force -ErrorAction Stop
:::PS::            $removed++; $bytes += $sz
:::PS::        } catch { $errors++ }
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
