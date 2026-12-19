@echo off
setlocal EnableExtensions EnableDelayedExpansion

:: ============================================================================
:: SIBIXEL SCRIPTS - Clear NVIDIA Shader Cache
:: Utility to safely clear rebuildable NVIDIA DXCache, GLCache, and OptixCache
:: ============================================================================

title Sibixel Scripts - Clear NVIDIA Shader Cache

:: Ensure working directory is script directory
cd /d "%~dp0"
set "SCRIPT_DIR=%~dp0"
if "%SCRIPT_DIR:~-1%"=="\" set "SCRIPT_DIR=%SCRIPT_DIR:~0,-1%"

:: Check for Administrator Privileges
net session >nul 2>&1
if %errorlevel% neq 0 (
    cls
    echo.
    echo ===============================================
    echo        SIBIXEL SCRIPTS
    echo        Clear NVIDIA Shader Cache
    echo ===============================================
    echo.
    echo Administrator privileges are required. Requesting elevation...
    echo.
    powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath '%~f0' -Verb RunAs" 2>nul
    if errorlevel 1 (
        echo.
        echo Administrative elevation was cancelled or failed.
        echo Exiting...
        echo.
        echo Press any key to exit...
        pause >nul
    )
    exit /b 0
)

cls
call :RUN_PS_WORKER
echo.
echo Press any key to exit...
pause >nul
exit /b %PS_ERR%

:RUN_PS_WORKER
set "TEMP_PS1=%TEMP%\Sibixel_Worker_%RANDOM%_%RANDOM%.ps1"
if exist "%TEMP_PS1%" del /f /q "%TEMP_PS1%" >nul 2>&1

:: Extract embedded PowerShell script lines marked with :::PS::
(
    for /f "tokens=1,* delims=:" %%A in ('findstr /b ":::PS::" "%~f0"') do (
        echo(%%B
    )
) > "%TEMP_PS1%"

if not exist "%TEMP_PS1%" (
    echo.
    echo ========================================
    echo                 ERROR                  
    echo ========================================
    echo   Failed to extract worker script.
    echo ========================================
    set "PS_ERR=1"
    exit /b 1
)

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%TEMP_PS1%" -ScriptDir "%SCRIPT_DIR%"
set "PS_ERR=%errorlevel%"

if exist "%TEMP_PS1%" del /f /q "%TEMP_PS1%" >nul 2>&1
exit /b %PS_ERR%

:: ============================================================================
:: EMBEDDED POWERSHELL WORKER SCRIPT
:: ============================================================================
:::PS::param (
:::PS::    [string]$ScriptDir = ''
:::PS::)
:::PS::
:::PS::$ScriptDir = if ($ScriptDir) { $ScriptDir.Trim('"', "'").TrimEnd('\') } else { '' }
:::PS::
:::PS::function Format-Size {
:::PS::    param([long]$Bytes)
:::PS::    if ($Bytes -ge 1GB) { return ('{0:N2} GB' -f ($Bytes / 1GB)) }
:::PS::    elseif ($Bytes -ge 1MB) { return ('{0:N2} MB' -f ($Bytes / 1MB)) }
:::PS::    elseif ($Bytes -ge 1KB) { return ('{0:N2} KB' -f ($Bytes / 1KB)) }
:::PS::    else { return "$Bytes Bytes" }
:::PS::}
:::PS::
:::PS::try {
:::PS::    Write-Host "===============================================" -ForegroundColor White
:::PS::    Write-Host "       SIBIXEL SCRIPTS - SYSTEM CLEANER        " -ForegroundColor White
:::PS::    Write-Host "===============================================" -ForegroundColor White
:::PS::    Write-Host ""
:::PS::
:::PS::    # Stage 1: Detect Windows Version
:::PS::    Write-Host '[ SYSTEM ]' -ForegroundColor Cyan
:::PS::    $os = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
:::PS::    if (-not $os) { $os = Get-WmiObject Win32_OperatingSystem -ErrorAction SilentlyContinue }
:::PS::
:::PS::    $regKey = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
:::PS::    $build = (Get-ItemProperty -Path $regKey -Name CurrentBuildNumber -ErrorAction SilentlyContinue).CurrentBuildNumber
:::PS::    $ubr = (Get-ItemProperty -Path $regKey -Name UBR -ErrorAction SilentlyContinue).UBR
:::PS::    $displayVer = (Get-ItemProperty -Path $regKey -Name DisplayVersion -ErrorAction SilentlyContinue).DisplayVersion
:::PS::    $productName = (Get-ItemProperty -Path $regKey -Name ProductName -ErrorAction SilentlyContinue).ProductName
:::PS::
:::PS::    if (-not $build) { $build = $os.BuildNumber }
:::PS::    $buildFull = if ($ubr) { "$build.$ubr" } else { "$build" }
:::PS::    $osFriendly = if ([int]$build -ge 22000) { 'Windows 11' } else { 'Windows 10' }
:::PS::    if ($displayVer) { $osFriendly += " ($displayVer)" }
:::PS::
:::PS::    $osSummary = "$osFriendly - $productName - Build: $buildFull"
:::PS::    Write-Host "  OS Version:     $osSummary" -ForegroundColor Green
:::PS::    Write-Host "  User:           $env:USERNAME" -ForegroundColor White
:::PS::    Write-Host "  Computer:       $env:COMPUTERNAME" -ForegroundColor White
:::PS::
:::PS::    # Stage 2: Check Admin Privileges
:::PS::    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
:::PS::    $adminStr = if ($isAdmin) { 'YES' } else { 'NO' }
:::PS::    Write-Host "  Administrator:  $adminStr" -ForegroundColor $(if ($isAdmin) { 'Green' } else { 'Red' })
:::PS::
:::PS::    if (-not $isAdmin) {
:::PS::        Write-Host ''
:::PS::        Write-Host '  [ERROR] Administrative privileges are required for this operation.' -ForegroundColor Red
:::PS::        exit 1
:::PS::    }
:::PS::
:::PS::    # Stage 3: Detect NVIDIA Shader Caches
:::PS::    $localAppData = [Environment]::GetFolderPath('LocalApplicationData')
:::PS::    if (-not $localAppData -or -not (Test-Path -LiteralPath $localAppData -ErrorAction SilentlyContinue)) {
:::PS::        $localAppData = $env:LOCALAPPDATA
:::PS::    }
:::PS::
:::PS::    $dxCache = [System.IO.Path]::Combine($localAppData, 'NVIDIA\DXCache')
:::PS::    $glCache = [System.IO.Path]::Combine($localAppData, 'NVIDIA\GLCache')
:::PS::    $optixCache = [System.IO.Path]::Combine($localAppData, 'NVIDIA\OptixCache')
:::PS::
:::PS::    $approvedTargets = @(
:::PS::        [System.IO.Path]::GetFullPath($dxCache),
:::PS::        [System.IO.Path]::GetFullPath($glCache),
:::PS::        [System.IO.Path]::GetFullPath($optixCache)
:::PS::    )
:::PS::
:::PS::    $targets = @(
:::PS::        @{ Name = 'DXCache';    Path = $dxCache },
:::PS::        @{ Name = 'GLCache';    Path = $glCache },
:::PS::        @{ Name = 'OptixCache'; Path = $optixCache }
:::PS::    )
:::PS::
:::PS::    function Get-CacheMetrics {
:::PS::        param([string]$Path)
:::PS::        if (-not (Test-Path -LiteralPath $Path -ErrorAction SilentlyContinue)) { return @{ Exists = $false; Size = 0; Files = 0; Dirs = 0 } }
:::PS::        $fileItems = Get-ChildItem -LiteralPath $Path -Recurse -File -ErrorAction SilentlyContinue
:::PS::        $dirItems  = Get-ChildItem -LiteralPath $Path -Recurse -Directory -ErrorAction SilentlyContinue
:::PS::        $totalBytes = 0
:::PS::        if ($fileItems) {
:::PS::            $measure = $fileItems | Measure-Object -Property Length -Sum
:::PS::            if ($measure.Sum) { $totalBytes = [long]$measure.Sum }
:::PS::        }
:::PS::        return @{ Exists = $true; Size = $totalBytes; Files = $(if ($fileItems) { $fileItems.Count } else { 0 }); Dirs = $(if ($dirItems) { $dirItems.Count } else { 0 }) }
:::PS::    }
:::PS::
:::PS::    Write-Host ''
:::PS::    Write-Host '[ NVIDIA SHADER CACHE ]' -ForegroundColor Cyan
:::PS::    $totalBeforeBytes = 0
:::PS::    $totalBeforeFiles = 0
:::PS::
:::PS::    foreach ($t in $targets) {
:::PS::        $m = Get-CacheMetrics -Path $t.Path
:::PS::        if ($m.Exists) {
:::PS::            $sizeStr = Format-Size -Bytes $m.Size
:::PS::            Write-Host ("  - {0,-11}: {1,10} ({2} files)" -f $t.Name, $sizeStr, $m.Files) -ForegroundColor Green
:::PS::            $totalBeforeBytes += $m.Size
:::PS::            $totalBeforeFiles += $m.Files
:::PS::        } else {
:::PS::            Write-Host ("  - {0,-11}: Not Found" -f $t.Name) -ForegroundColor DarkGray
:::PS::        }
:::PS::    }
:::PS::
:::PS::    $formattedTotalBefore = Format-Size -Bytes $totalBeforeBytes
:::PS::    Write-Host ("  Total Cache:    {0,10} ({1} files)" -f $formattedTotalBefore, $totalBeforeFiles) -ForegroundColor Yellow
:::PS::
:::PS::    # Stage 4: Perform Cleanup
:::PS::    Write-Host ''
:::PS::    Write-Host '[ CLEANUP IN PROGRESS ]' -ForegroundColor Cyan
:::PS::
:::PS::    $deletedFiles = 0
:::PS::    $skippedFiles = 0
:::PS::    $recoveredTarget = [long]0
:::PS::
:::PS::    foreach ($t in $targets) {
:::PS::        $canonicalTarget = [System.IO.Path]::GetFullPath($t.Path)
:::PS::        if (-not ($approvedTargets -contains $canonicalTarget)) {
:::PS::            Write-Host "  [ERROR] Path validation failed for $($t.Name)" -ForegroundColor Red
:::PS::            continue
:::PS::        }
:::PS::        if (-not (Test-Path -LiteralPath $t.Path -ErrorAction SilentlyContinue)) { continue }
:::PS::
:::PS::        Write-Host "  Clearing $($t.Name) contents under $($t.Path)..." -ForegroundColor Cyan
:::PS::        $topItems = @(Get-ChildItem -LiteralPath $t.Path -Force -ErrorAction SilentlyContinue)
:::PS::        foreach ($item in $topItems) {
:::PS::            $itemSizeBytes = [long]0
:::PS::            if ($item.PSIsContainer) {
:::PS::                $subFiles = Get-ChildItem -LiteralPath $item.FullName -Recurse -File -ErrorAction SilentlyContinue
:::PS::                if ($subFiles) {
:::PS::                    $mSub = $subFiles | Measure-Object -Property Length -Sum
:::PS::                    if ($mSub.Sum) { $itemSizeBytes = [long]$mSub.Sum }
:::PS::                }
:::PS::            } else {
:::PS::                $itemSizeBytes = [long]$item.Length
:::PS::            }
:::PS::
:::PS::            try {
:::PS::                Remove-Item -LiteralPath $item.FullName -Recurse -Force -ErrorAction Stop
:::PS::                $deletedFiles++
:::PS::                $recoveredTarget += $itemSizeBytes
:::PS::            } catch {
:::PS::                $skippedFiles++
:::PS::                Write-Host "  [WARNING] Locked or in-use item skipped: $($item.Name)" -ForegroundColor Yellow
:::PS::            }
:::PS::        }
:::PS::    }
:::PS::
:::PS::    # Stage 5: Final Metrics Verification
:::PS::    $totalAfterBytes = 0
:::PS::    $totalAfterFiles = 0
:::PS::    foreach ($t in $targets) {
:::PS::        $m = Get-CacheMetrics -Path $t.Path
:::PS::        if ($m.Exists) {
:::PS::            $totalAfterBytes += $m.Size
:::PS::            $totalAfterFiles += $m.Files
:::PS::        }
:::PS::    }
:::PS::
:::PS::    $recoveredFormatted = Format-Size -Bytes $recoveredTarget
:::PS::    $formattedTotalAfter = Format-Size -Bytes $totalAfterBytes
:::PS::    $overallStatus = if ($skippedFiles -eq 0) { 'SUCCESS' } else { 'PARTIAL SUCCESS' }
:::PS::
:::PS::    Write-Host ''
:::PS::    Write-Host '[ RESULT ]' -ForegroundColor Cyan
:::PS::    Write-Host "  Overall Status:            $overallStatus" -ForegroundColor $(if ($overallStatus -eq 'SUCCESS') { 'Green' } else { 'Yellow' })
:::PS::    Write-Host "  Initial Cache Size:        $formattedTotalBefore ($totalBeforeFiles files)" -ForegroundColor White
:::PS::    Write-Host "  Remaining Cache Size:      $formattedTotalAfter ($totalAfterFiles files)" -ForegroundColor White
:::PS::    Write-Host "  Deleted Items:             $deletedFiles" -ForegroundColor White
:::PS::    Write-Host "  Skipped / Locked Items:    $skippedFiles" -ForegroundColor White
:::PS::    Write-Host "  Space Recovered:           $recoveredFormatted" -ForegroundColor Green
:::PS::    Write-Host ''
:::PS::
:::PS::    if ($overallStatus -eq 'SUCCESS') {
:::PS::        Write-Host '===================================================' -ForegroundColor Green
:::PS::        Write-Host ' SUCCESS: NVIDIA shader cache cleared successfully.' -ForegroundColor Green
:::PS::        Write-Host " Total Space Recovered: $recoveredFormatted" -ForegroundColor Green
:::PS::        Write-Host '===================================================' -ForegroundColor Green
:::PS::    } else {
:::PS::        Write-Host '===================================================' -ForegroundColor Yellow
:::PS::        Write-Host ' PARTIAL SUCCESS: NVIDIA shader cache cleared with warnings.' -ForegroundColor Yellow
:::PS::        Write-Host " Total Space Recovered: $recoveredFormatted" -ForegroundColor Yellow
:::PS::        Write-Host " $skippedFiles locked items were skipped." -ForegroundColor Yellow
:::PS::        Write-Host '===================================================' -ForegroundColor Yellow
:::PS::    }
:::PS::} catch {
:::PS::    Write-Host ''
:::PS::    Write-Host '========================================' -ForegroundColor Red
:::PS::    Write-Host '                 ERROR                  ' -ForegroundColor Red
:::PS::    Write-Host '========================================' -ForegroundColor Red
:::PS::    Write-Host "  Operation encountered an error." -ForegroundColor Red
:::PS::    Write-Host "  Reason: $_" -ForegroundColor Red
:::PS::    Write-Host '========================================' -ForegroundColor Red
:::PS::    exit 1
:::PS::}
