@echo off
setlocal EnableExtensions EnableDelayedExpansion
title Sibixel Scripts - Brave Browser Cache Cleanup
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
:::PS::function Test-SafePath([string]$p) {
:::PS::    if ([string]::IsNullOrWhiteSpace($p)) { return $false }
:::PS::    $full = [IO.Path]::GetFullPath($p).TrimEnd('\')
:::PS::    if ($full -match '^[A-Za-z]:$' -or $full -eq $env:USERPROFILE.TrimEnd('\')) { return $false }
:::PS::    if (-not (Test-Path -LiteralPath $full)) { return $false }
:::PS::    $item = Get-Item -LiteralPath $full -Force
:::PS::    if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { return $false }
:::PS::    return $true
:::PS::}
:::PS::Write-Host "=== SIBIXEL SCRIPTS: Brave Browser Cache Cleanup ==="
:::PS::$running = Get-Process -Name 'brave' -ErrorAction SilentlyContinue
:::PS::if ($running) {
:::PS::    Write-Host "SKIPPED: Brave Browser (brave.exe) is currently running. Close Brave first."
:::PS::    Write-Host "Space Recovered: 0 Bytes"
:::PS::    exit 0
:::PS::}
:::PS::$userData = Join-Path $env:LOCALAPPDATA 'BraveSoftware\Brave-Browser\User Data'
:::PS::if (-not (Test-SafePath $userData)) {
:::PS::    Write-Host "SKIPPED: Brave Browser is not installed (User Data directory not found)."
:::PS::    Write-Host "Space Recovered: 0 Bytes"
:::PS::    exit 0
:::PS::}
:::PS::$profiles = Get-ChildItem -LiteralPath $userData -Directory -Force | Where-Object {
:::PS::    -not ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) -and
:::PS::    ($_.Name -eq 'Default' -or $_.Name -like 'Profile *') -and
:::PS::    (Test-Path -LiteralPath (Join-Path $_.FullName 'Preferences'))
:::PS::}
:::PS::$processed = 0; $removed = 0; $errors = 0; [long]$bytes = 0
:::PS::foreach ($prof in $profiles) {
:::PS::    foreach ($sub in @('Cache\Cache_Data', 'Cache', 'Code Cache', 'GPUCache')) {
:::PS::        $cDir = Join-Path $prof.FullName $sub
:::PS::        if (-not (Test-SafePath $cDir)) { continue }
:::PS::        Write-Host "Cleaning Brave profile [$($prof.Name)]: $cDir"
:::PS::        $files = Get-ChildItem -LiteralPath $cDir -File -Recurse -Force | Where-Object { -not ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) }
:::PS::        foreach ($f in $files) {
:::PS::            $processed++
:::PS::            $sz = $f.Length
:::PS::            try { Remove-Item -LiteralPath $f.FullName -Force -ErrorAction Stop; $removed++; $bytes += $sz } catch { $errors++ }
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
