@echo off
setlocal EnableExtensions EnableDelayedExpansion
title Sibixel Scripts - Mozilla Firefox Cache Cleanup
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
:::PS::Write-Host "=== SIBIXEL SCRIPTS: Mozilla Firefox Cache Cleanup ==="
:::PS::$running = Get-Process -Name 'firefox' -ErrorAction SilentlyContinue
:::PS::if ($running) {
:::PS::    Write-Host "SKIPPED: Mozilla Firefox (firefox.exe) is currently running. Close Firefox first."
:::PS::    Write-Host "Space Recovered: 0 Bytes"
:::PS::    exit 0
:::PS::}
:::PS::$profileRoots = New-Object System.Collections.Generic.List[string]
:::PS::$stdRoaming = Join-Path $env:APPDATA 'Mozilla\Firefox\Profiles'
:::PS::$stdLocal = Join-Path $env:LOCALAPPDATA 'Mozilla\Firefox\Profiles'
:::PS::if (Test-SafePath $stdRoaming) { $profileRoots.Add($stdRoaming) }
:::PS::if (Test-SafePath $stdLocal) { $profileRoots.Add($stdLocal) }
:::PS::$pkgRoot = Join-Path $env:LOCALAPPDATA 'Packages'
:::PS::if (Test-Path -LiteralPath $pkgRoot) {
:::PS::    Get-ChildItem -LiteralPath $pkgRoot -Filter 'Mozilla.Firefox_*' -Directory -Force | ForEach-Object {
:::PS::        $msixProfiles = Join-Path $_.FullName 'LocalCache\Roaming\Mozilla\Firefox\Profiles'
:::PS::        if (Test-SafePath $msixProfiles) { $profileRoots.Add($msixProfiles) }
:::PS::        $msixLocal = Join-Path $_.FullName 'LocalCache\Local\Mozilla\Firefox\Profiles'
:::PS::        if (Test-SafePath $msixLocal) { $profileRoots.Add($msixLocal) }
:::PS::    }
:::PS::}
:::PS::$validProfiles = New-Object System.Collections.Generic.List[string]
:::PS::foreach ($root in ($profileRoots | Select-Object -Unique)) {
:::PS::    Get-ChildItem -LiteralPath $root -Directory -Force | ForEach-Object {
:::PS::        if (-not ($_.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
:::PS::            $validProfiles.Add($_.FullName)
:::PS::        }
:::PS::    }
:::PS::}
:::PS::if ($validProfiles.Count -eq 0) {
:::PS::    Write-Host "SKIPPED: Mozilla Firefox is not installed or no valid profiles were found."
:::PS::    Write-Host "Space Recovered: 0 Bytes"
:::PS::    exit 0
:::PS::}
:::PS::$processed = 0; $removed = 0; $errors = 0; [long]$bytes = 0
:::PS::foreach ($profPath in $validProfiles) {
:::PS::    $cDir = Join-Path $profPath 'cache2'
:::PS::    if (-not (Test-SafePath $cDir)) { continue }
:::PS::    Write-Host "Cleaning Firefox profile cache: $cDir"
:::PS::    $files = Get-ChildItem -LiteralPath $cDir -File -Recurse -Force | Where-Object { -not ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) }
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
:::PS::else { Write-Host "Status: SUCCESS" }
:::PS::exit 0
