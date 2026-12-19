@echo off
setlocal EnableExtensions EnableDelayedExpansion
title Sibixel Scripts - DaVinci Resolve Cache Cleanup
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
:::PS::Write-Host "=== SIBIXEL SCRIPTS: DaVinci Resolve Cache Cleanup ==="
:::PS::$running = Get-Process -Name @('Resolve', 'DPDecoder') -ErrorAction SilentlyContinue
:::PS::if ($running) {
:::PS::    Write-Host "SKIPPED: DaVinci Resolve is currently running. Close Resolve first."
:::PS::    Write-Host "Space Recovered: 0 Bytes"
:::PS::    exit 0
:::PS::}
:::PS::$cfg = Join-Path $env:APPDATA 'Blackmagic Design\DaVinci Resolve\Preferences\config.user.xml'
:::PS::$targets = @()
:::PS::if (Test-Path -LiteralPath $cfg) {
:::PS::    $xmlText = Get-Content -LiteralPath $cfg -Raw
:::PS::    $matches = [regex]::Matches($xmlText, '<MediaStorage>([^<]+)</MediaStorage>')
:::PS::    foreach ($m in $matches) {
:::PS::        $vol = $m.Groups[1].Value.Trim()
:::PS::        $cc = Join-Path $vol 'CacheClip'
:::PS::        if (Test-SafePath $cc) { $targets += $cc }
:::PS::    }
:::PS::}
:::PS::if ($targets.Count -eq 0) {
:::PS::    Write-Host "SKIPPED: No configured CacheClip directory could be reliably identified from config.user.xml."
:::PS::    Write-Host "Space Recovered: 0 Bytes"
:::PS::    exit 0
:::PS::}
:::PS::$targets = $targets | Select-Object -Unique
:::PS::$processed = 0; $removed = 0; $errors = 0; [long]$bytes = 0
:::PS::foreach ($dir in $targets) {
:::PS::    Write-Host "Target verified (CacheClip): $dir"
:::PS::    $files = Get-ChildItem -LiteralPath $dir -File -Recurse -Force | Where-Object { -not ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) }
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
:::PS::else { Write-Host "Status: SUCCESS"; Write-Host "Note: Render cache will be recreated when timelines are played." }
:::PS::exit 0
