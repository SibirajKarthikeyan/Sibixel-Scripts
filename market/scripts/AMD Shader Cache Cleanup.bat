@echo off
setlocal EnableExtensions EnableDelayedExpansion
title Sibixel Scripts - AMD Shader Cache Cleanup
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
:::PS::function Test-SafeAmdCachePath([string]$p, [string]$amdRoot) {
:::PS::    if ([string]::IsNullOrWhiteSpace($p)) { return $false }
:::PS::    $full = [IO.Path]::GetFullPath($p).TrimEnd('\')
:::PS::    $rootFull = [IO.Path]::GetFullPath($amdRoot).TrimEnd('\')
:::PS::    if (-not $full.StartsWith($rootFull + '\', [StringComparison]::OrdinalIgnoreCase)) { return $false }
:::PS::    if (-not (Test-Path -LiteralPath $full)) { return $false }
:::PS::    $item = Get-Item -LiteralPath $full -Force
:::PS::    if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { return $false }
:::PS::    return $true
:::PS::}
:::PS::Write-Host "=== SIBIXEL SCRIPTS: AMD Shader Cache Cleanup ==="
:::PS::Write-Host "Note: Close games and GPU-accelerated applications before cleaning shader caches."
:::PS::$amdRoot = Join-Path $env:LOCALAPPDATA 'AMD'
:::PS::$approved = @('DX9Cache', 'DxCache', 'DxcCache', 'OglCache', 'GLCache', 'VkCache', 'OglpCache')
:::PS::$foundAny = $false
:::PS::$processed = 0; $removed = 0; $errors = 0; [long]$bytes = 0
:::PS::foreach ($name in $approved) {
:::PS::    $dir = Join-Path $amdRoot $name
:::PS::    if (-not (Test-SafeAmdCachePath $dir $amdRoot)) { continue }
:::PS::    $foundAny = $true
:::PS::    Write-Host "Cleaning verified AMD cache: $dir"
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
:::PS::if (-not $foundAny) {
:::PS::    Write-Host "No AMD shader cache folders were found."
:::PS::    Write-Host "Space Recovered: 0 Bytes"
:::PS::    Write-Host "Status: NOTHING TO CLEAN"
:::PS::    exit 0
:::PS::}
:::PS::Write-Host "Files Processed : $processed"
:::PS::Write-Host "Files Removed   : $removed"
:::PS::Write-Host "Locked / Skipped: $errors"
:::PS::Write-Host "Space Recovered: $(Format-Size $bytes)"
:::PS::if ($processed -eq 0) { Write-Host "Status: NOTHING TO CLEAN" }
:::PS::elseif ($errors -gt 0 -and $removed -gt 0) { Write-Host "Status: PARTIAL SUCCESS" }
:::PS::elseif ($errors -gt 0 -and $removed -eq 0) { Write-Host "Status: FAILED"; exit 1 }
:::PS::else {
:::PS::    Write-Host "Status: SUCCESS"
:::PS::    Write-Host "Note: Shaders will be recompiled on next game/app launch."
:::PS::}
:::PS::exit 0
