@echo off
setlocal EnableExtensions EnableDelayedExpansion
title Sibixel Scripts - Python pip Cache Cleanup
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
:::PS::Write-Host "=== SIBIXEL SCRIPTS: Python pip Cache Cleanup ==="
:::PS::$interpreters = New-Object System.Collections.Generic.List[string]
:::PS::if (Get-Command 'py' -ErrorAction SilentlyContinue) { $interpreters.Add('py') }
:::PS::if (Get-Command 'python' -ErrorAction SilentlyContinue) { $interpreters.Add('python') }
:::PS::if ($interpreters.Count -eq 0) {
:::PS::    Write-Host "SKIPPED: Python / pip is not installed or not in PATH."
:::PS::    Write-Host "Space Recovered: 0 Bytes"
:::PS::    exit 0
:::PS::}
:::PS::$seenCaches = @{}
:::PS::$purgedAny = $false
:::PS::$failedAny = $false
:::PS::[long]$totalRecovered = 0
:::PS::foreach ($cmd in $interpreters) {
:::PS::    $cacheDir = (& $cmd -m pip cache dir 2>$null | Out-String).Trim()
:::PS::    if ([string]::IsNullOrWhiteSpace($cacheDir) -or -not (Test-Path -LiteralPath $cacheDir)) { continue }
:::PS::    $normDir = [IO.Path]::GetFullPath($cacheDir).TrimEnd('\').ToLowerInvariant()
:::PS::    if ($seenCaches.ContainsKey($normDir)) { continue }
:::PS::    $seenCaches[$normDir] = $true
:::PS::    Write-Host "Verified pip cache ($cmd): $cacheDir"
:::PS::    [long]$before = (Get-ChildItem -LiteralPath $cacheDir -File -Recurse -Force | Measure-Object -Property Length -Sum).Sum
:::PS::    if ($null -eq $before) { $before = 0 }
:::PS::    $out = & $cmd -m pip cache purge 2>&1 | Out-String
:::PS::    $ec = $LASTEXITCODE
:::PS::    if (-not [string]::IsNullOrWhiteSpace($out)) { Write-Host $out.Trim() }
:::PS::    [long]$after = 0
:::PS::    if (Test-Path -LiteralPath $cacheDir) {
:::PS::        $after = (Get-ChildItem -LiteralPath $cacheDir -File -Recurse -Force | Measure-Object -Property Length -Sum).Sum
:::PS::        if ($null -eq $after) { $after = 0 }
:::PS::    }
:::PS::    $diff = [Math]::Max([long]0, $before - $after)
:::PS::    $totalRecovered += $diff
:::PS::    if ($ec -eq 0) { $purgedAny = $true } else { $failedAny = $true }
:::PS::}
:::PS::if ($seenCaches.Count -eq 0) {
:::PS::    Write-Host "No active pip cache directory was found."
:::PS::    Write-Host "Space Recovered: 0 Bytes"
:::PS::    Write-Host "Status: NOTHING TO CLEAN"
:::PS::    exit 0
:::PS::}
:::PS::Write-Host "Space Recovered: $(Format-Size $totalRecovered)"
:::PS::if ($failedAny -and $purgedAny) { Write-Host "Status: PARTIAL SUCCESS" }
:::PS::elseif ($failedAny) { Write-Host "Status: FAILED"; exit 1 }
:::PS::else {
:::PS::    Write-Host "Status: SUCCESS"
:::PS::    Write-Host "Note: Future pip installations may need to download or rebuild packages again."
:::PS::}
:::PS::exit 0
