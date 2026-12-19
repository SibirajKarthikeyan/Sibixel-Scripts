@echo off
setlocal EnableExtensions EnableDelayedExpansion

:: ============================================================================
:: SIBIXEL SCRIPTS - Clear Windows Update Cache
:: Utility to safely clear Windows Update download cache (%SystemRoot%\SoftwareDistribution\Download)
:: ============================================================================

title Sibixel Scripts - Clear Windows Update Cache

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
    echo        Clear Windows Update Cache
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
:::PS::    # Stage 1: OS Detection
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
:::PS::    # Stage 2: Admin Rights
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
:::PS::    # Stage 3: Target Path Safety Check
:::PS::    $targetPathRaw = Join-Path $env:SystemRoot 'SoftwareDistribution\Download'
:::PS::    if (-not (Test-Path -LiteralPath $targetPathRaw -ErrorAction SilentlyContinue)) {
:::PS::        Write-Host ''
:::PS::        Write-Host "  [ERROR] Target download folder does not exist: $targetPathRaw" -ForegroundColor Red
:::PS::        exit 1
:::PS::    }
:::PS::
:::PS::    $resolvedPath = [System.IO.Path]::GetFullPath($targetPathRaw)
:::PS::    $normalized = $resolvedPath.TrimEnd('\').ToLower()
:::PS::    $expectedSuffix = '\softwaredistribution\download'
:::PS::
:::PS::    if (-not $normalized.EndsWith($expectedSuffix)) {
:::PS::        Write-Host ''
:::PS::        Write-Host "  [FATAL ERROR] Path safety check failed: $resolvedPath" -ForegroundColor Red
:::PS::        exit 1
:::PS::    }
:::PS::
:::PS::    # Stage 4: Detect Service State
:::PS::    $svcName = 'wuauserv'
:::PS::    $svc = Get-Service -Name $svcName -ErrorAction SilentlyContinue
:::PS::    if (-not $svc) {
:::PS::        Write-Host ''
:::PS::        Write-Host "  [ERROR] Service '$svcName' not found on system." -ForegroundColor Red
:::PS::        exit 1
:::PS::    }
:::PS::    $svcStateBefore = $svc.Status.ToString()
:::PS::
:::PS::    # Stage 5: Calculate Initial Cache Metrics
:::PS::    function Get-CacheMetrics {
:::PS::        param([string]$Path)
:::PS::        if (-not (Test-Path -LiteralPath $Path -ErrorAction SilentlyContinue)) { return @{ Exists = $false; FileCount = 0; DirCount = 0; TotalSize = 0 } }
:::PS::        $fileItems = Get-ChildItem -LiteralPath $Path -Recurse -File -ErrorAction SilentlyContinue
:::PS::        $dirItems  = Get-ChildItem -LiteralPath $Path -Recurse -Directory -ErrorAction SilentlyContinue
:::PS::        $totalSize = 0
:::PS::        if ($fileItems) {
:::PS::            $measure = $fileItems | Measure-Object -Property Length -Sum
:::PS::            if ($measure.Sum) { $totalSize = [long]$measure.Sum }
:::PS::        }
:::PS::        return @{ Exists = $true; FileCount = $(if ($fileItems) { $fileItems.Count } else { 0 }); DirCount = $(if ($dirItems) { $dirItems.Count } else { 0 }); TotalSize = $totalSize }
:::PS::    }
:::PS::
:::PS::    $cacheBefore = Get-CacheMetrics -Path $resolvedPath
:::PS::    $formattedSizeBefore = Format-Size -Bytes $cacheBefore.TotalSize
:::PS::
:::PS::    Write-Host ''
:::PS::    Write-Host '[ WINDOWS UPDATE CACHE ]' -ForegroundColor Cyan
:::PS::    Write-Host "  Path:           $resolvedPath" -ForegroundColor White
:::PS::    Write-Host "  Files:          $($cacheBefore.FileCount)" -ForegroundColor White
:::PS::    Write-Host "  Directories:    $($cacheBefore.DirCount)" -ForegroundColor White
:::PS::    Write-Host "  Size:           $formattedSizeBefore" -ForegroundColor White
:::PS::    Write-Host "  Service State:  $svcStateBefore ($svcName)" -ForegroundColor White
:::PS::
:::PS::    # Service State Management
:::PS::    $svcWasRunning = ($svcStateBefore -eq 'Running')
:::PS::    $stoppedSvc = $false
:::PS::    $svcStopFailed = $false
:::PS::
:::PS::    Write-Host ''
:::PS::    Write-Host '[ SERVICE MANAGEMENT ]' -ForegroundColor Cyan
:::PS::    if ($svcWasRunning) {
:::PS::        Write-Host "  Stopping $svcName service for safe cache access..." -ForegroundColor Yellow
:::PS::        try {
:::PS::            Stop-Service -Name $svcName -Force -ErrorAction Stop
:::PS::            $svc.WaitForStatus([System.ServiceProcess.ServiceControllerStatus]::Stopped, [TimeSpan]::FromSeconds(10))
:::PS::            $stoppedSvc = $true
:::PS::            Write-Host "  $svcName service stopped successfully." -ForegroundColor Green
:::PS::        } catch {
:::PS::            $svcStopFailed = $true
:::PS::            Write-Host "  [WARNING] Failed to stop $svcName service: $_" -ForegroundColor Yellow
:::PS::            Write-Host '  Proceeding with cleanup. Locked files will be skipped.' -ForegroundColor Yellow
:::PS::        }
:::PS::    } else {
:::PS::        Write-Host "  $svcName service is currently STOPPED. Keeping service stopped before cleanup." -ForegroundColor DarkGray
:::PS::    }
:::PS::
:::PS::    # Perform Cleanup
:::PS::    Write-Host ''
:::PS::    Write-Host '[ CLEANUP IN PROGRESS ]' -ForegroundColor Cyan
:::PS::
:::PS::    $deletedFilesCount = 0
:::PS::    $deletedDirsCount  = 0
:::PS::    $skippedItemsCount = 0
:::PS::    $recoveredTarget   = [long]0
:::PS::
:::PS::    $topLevelItems = @(Get-ChildItem -LiteralPath $resolvedPath -Force -ErrorAction SilentlyContinue)
:::PS::    foreach ($item in $topLevelItems) {
:::PS::        $itemSizeBytes = [long]0
:::PS::        if ($item.PSIsContainer) {
:::PS::            $subFiles = Get-ChildItem -LiteralPath $item.FullName -Recurse -File -ErrorAction SilentlyContinue
:::PS::            if ($subFiles) {
:::PS::                $mSub = $subFiles | Measure-Object -Property Length -Sum
:::PS::                if ($mSub.Sum) { $itemSizeBytes = [long]$mSub.Sum }
:::PS::            }
:::PS::        } else {
:::PS::            $itemSizeBytes = [long]$item.Length
:::PS::        }
:::PS::
:::PS::        try {
:::PS::            Remove-Item -LiteralPath $item.FullName -Recurse -Force -ErrorAction Stop
:::PS::            if ($item.PSIsContainer) { $deletedDirsCount++ } else { $deletedFilesCount++ }
:::PS::            $recoveredTarget += $itemSizeBytes
:::PS::        } catch {
:::PS::            $skippedItemsCount++
:::PS::            Write-Host "  [WARNING] Skipped locked/in-use item: $($item.Name)" -ForegroundColor Yellow
:::PS::        }
:::PS::    }
:::PS::
:::PS::    # Restore Service State
:::PS::    Write-Host ''
:::PS::    Write-Host '[ SERVICE RESTORATION ]' -ForegroundColor Cyan
:::PS::    $svcRestored = $false
:::PS::    $svcRestorationResult = 'N/A'
:::PS::
:::PS::    if ($svcWasRunning) {
:::PS::        if ($stoppedSvc) {
:::PS::            Write-Host "  Restoring $svcName service to RUNNING state..." -ForegroundColor Yellow
:::PS::            try {
:::PS::                Start-Service -Name $svcName -ErrorAction Stop
:::PS::                $svc.WaitForStatus([System.ServiceProcess.ServiceControllerStatus]::Running, [TimeSpan]::FromSeconds(10))
:::PS::                $svcRestored = $true
:::PS::                $svcRestorationResult = 'SUCCESS (Restored to Running)'
:::PS::                Write-Host "  $svcName service restored to RUNNING successfully." -ForegroundColor Green
:::PS::            } catch {
:::PS::                $svcRestorationResult = "FAILED to restore: $_"
:::PS::                Write-Host "  [ERROR] Failed to restore $svcName service: $_" -ForegroundColor Red
:::PS::            }
:::PS::        } else {
:::PS::            $svcRestorationResult = 'FAILED (Service could not be stopped initially)'
:::PS::            Write-Host "  [WARNING] $svcName was not stopped earlier; status left as is." -ForegroundColor Yellow
:::PS::        }
:::PS::    } else {
:::PS::        $svcRestorationResult = 'PRESERVED (Kept stopped as found before cleanup)'
:::PS::        Write-Host "  $svcName service preserved in STOPPED state (matching initial state)." -ForegroundColor DarkGray
:::PS::    }
:::PS::
:::PS::    $svcStateAfter = (Get-Service -Name $svcName -ErrorAction SilentlyContinue).Status.ToString()
:::PS::    $cacheAfter = Get-CacheMetrics -Path $resolvedPath
:::PS::    $formattedSizeAfter = Format-Size -Bytes $cacheAfter.TotalSize
:::PS::    $recoveredFormatted = Format-Size -Bytes $recoveredTarget
:::PS::
:::PS::    $overallStatus = 'SUCCESS'
:::PS::    if ($svcWasRunning -and -not $svcRestored) { $overallStatus = 'PARTIAL SUCCESS' }
:::PS::    if ($skippedItemsCount -gt 0) {
:::PS::        if ($recoveredTarget -gt 0) { $overallStatus = 'PARTIAL SUCCESS' } else { $overallStatus = 'FAILED' }
:::PS::    }
:::PS::
:::PS::    Write-Host ''
:::PS::    Write-Host '[ RESULT ]' -ForegroundColor Cyan
:::PS::    Write-Host "  Overall Status:            $overallStatus" -ForegroundColor $(if ($overallStatus -eq 'SUCCESS') { 'Green' } elseif ($overallStatus -eq 'PARTIAL SUCCESS') { 'Yellow' } else { 'Red' })
:::PS::    Write-Host "  Service State Before:      $svcStateBefore" -ForegroundColor White
:::PS::    Write-Host "  Service State After:       $svcStateAfter" -ForegroundColor White
:::PS::    Write-Host "  Service Restoration:       $svcRestorationResult" -ForegroundColor White
:::PS::    Write-Host "  Initial Cache Size:        $formattedSizeBefore ($($cacheBefore.FileCount) files, $($cacheBefore.DirCount) folders)" -ForegroundColor White
:::PS::    Write-Host "  Remaining Cache Size:      $formattedSizeAfter ($($cacheAfter.FileCount) files, $($cacheAfter.DirCount) folders)" -ForegroundColor White
:::PS::    Write-Host "  Deleted Items Count:       $($deletedFilesCount + $deletedDirsCount)" -ForegroundColor White
:::PS::    Write-Host "  Skipped / In-Use Items:    $skippedItemsCount" -ForegroundColor White
:::PS::    Write-Host "  Space Recovered:           $recoveredFormatted" -ForegroundColor Green
:::PS::    Write-Host ''
:::PS::
:::PS::    if ($overallStatus -eq 'SUCCESS') {
:::PS::        Write-Host '===================================================' -ForegroundColor Green
:::PS::        Write-Host ' SUCCESS: Windows Update download cache cleared.' -ForegroundColor Green
:::PS::        Write-Host " Total Space Recovered: $recoveredFormatted" -ForegroundColor Green
:::PS::        Write-Host '===================================================' -ForegroundColor Green
:::PS::    } elseif ($overallStatus -eq 'PARTIAL SUCCESS') {
:::PS::        Write-Host '===================================================' -ForegroundColor Yellow
:::PS::        Write-Host ' PARTIAL SUCCESS: Windows Update cache cleared with warnings.' -ForegroundColor Yellow
:::PS::        Write-Host " Total Space Recovered: $recoveredFormatted" -ForegroundColor Yellow
:::PS::        if ($skippedItemsCount -gt 0) { Write-Host ' Some locked or in-use files were skipped.' -ForegroundColor Yellow }
:::PS::        if ($svcWasRunning -and -not $svcRestored) { Write-Host " WARNING: $svcName service could not be restored to Running state." -ForegroundColor Yellow }
:::PS::        Write-Host '===================================================' -ForegroundColor Yellow
:::PS::    } else {
:::PS::        Write-Host '===================================================' -ForegroundColor Red
:::PS::        Write-Host ' FAILED: Windows Update cache cleanup encountered errors.' -ForegroundColor Red
:::PS::        Write-Host '===================================================' -ForegroundColor Red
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
