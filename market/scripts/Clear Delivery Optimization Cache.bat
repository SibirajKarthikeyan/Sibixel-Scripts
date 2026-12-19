@echo off
setlocal EnableExtensions EnableDelayedExpansion

:: ============================================================================
:: SIBIXEL SCRIPTS - Clear Delivery Optimization Cache
:: Utility to safely clear Windows Delivery Optimization cache
:: ============================================================================

title Sibixel Scripts - Clear Delivery Optimization Cache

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
    echo    Clear Delivery Optimization Cache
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
:::PS::    # Stage 3: Detect DoSvc Service State
:::PS::    $svcName = 'DoSvc'
:::PS::    $svc = Get-Service -Name $svcName -ErrorAction SilentlyContinue
:::PS::    if (-not $svc) {
:::PS::        Write-Host ''
:::PS::        Write-Host "  [ERROR] Service '$svcName' (Delivery Optimization) not found on system." -ForegroundColor Red
:::PS::        exit 1
:::PS::    }
:::PS::    $svcStateBefore = $svc.Status.ToString()
:::PS::
:::PS::    # Stage 4: Detect Cache Mechanism & Locations
:::PS::    $hasCmdlet = [bool](Get-Command Delete-DeliveryOptimizationCache -ErrorAction SilentlyContinue)
:::PS::    $mechanismStr = if ($hasCmdlet) { 'Native Windows DeliveryOptimization API (Delete-DeliveryOptimizationCache)' } else { 'Filesystem DeliveryOptimization Cache Folder' }
:::PS::
:::PS::    $targetPaths = @(
:::PS::        (Join-Path $env:SystemRoot 'ServiceProfiles\NetworkService\AppData\Local\Microsoft\Windows\DeliveryOptimization\Cache'),
:::PS::        (Join-Path $env:ProgramData 'Microsoft\Windows\DeliveryOptimization\Cache')
:::PS::    )
:::PS::
:::PS::    $validPaths = @()
:::PS::    foreach ($tp in $targetPaths) {
:::PS::        if (Test-Path -LiteralPath $tp -ErrorAction SilentlyContinue) {
:::PS::            $full = [System.IO.Path]::GetFullPath($tp)
:::PS::            $norm = $full.TrimEnd('\').ToLower()
:::PS::            if ($norm.EndsWith('\deliveryoptimization\cache')) {
:::PS::                $validPaths += $full
:::PS::            }
:::PS::        }
:::PS::    }
:::PS::
:::PS::    # Calculate Cache Metrics
:::PS::    $totalFilesBefore = 0
:::PS::    $totalDirsBefore  = 0
:::PS::    $totalBytesBefore = 0
:::PS::    $hasCalculatedSize = $false
:::PS::
:::PS::    if ($validPaths.Count -gt 0) {
:::PS::        foreach ($vp in $validPaths) {
:::PS::            $files = Get-ChildItem -LiteralPath $vp -Recurse -File -ErrorAction SilentlyContinue
:::PS::            $dirs  = Get-ChildItem -LiteralPath $vp -Recurse -Directory -ErrorAction SilentlyContinue
:::PS::            if ($files) {
:::PS::                $m = $files | Measure-Object -Property Length -Sum
:::PS::                if ($m.Sum) { $totalBytesBefore += [long]$m.Sum }
:::PS::                $totalFilesBefore += $files.Count
:::PS::            }
:::PS::            if ($dirs) { $totalDirsBefore += $dirs.Count }
:::PS::        }
:::PS::        $hasCalculatedSize = $true
:::PS::    }
:::PS::
:::PS::    if ($hasCmdlet -and $totalFilesBefore -eq 0) {
:::PS::        try {
:::PS::            $doStatus = Get-DeliveryOptimizationStatus -ErrorAction SilentlyContinue
:::PS::            if ($doStatus) {
:::PS::                $totalFilesBefore = $doStatus.Count
:::PS::            }
:::PS::        } catch { }
:::PS::    }
:::PS::
:::PS::    $formattedSizeBefore = if ($hasCalculatedSize) { Format-Size -Bytes $totalBytesBefore } else { '0 Bytes' }
:::PS::    $primaryPathStr = if ($validPaths.Count -gt 0) { $validPaths[0] } else { 'System Managed (DeliveryOptimization Service)' }
:::PS::
:::PS::    Write-Host ''
:::PS::    Write-Host '[ DELIVERY OPTIMIZATION CACHE ]' -ForegroundColor Cyan
:::PS::    Write-Host "  Mechanism:      $mechanismStr" -ForegroundColor White
:::PS::    Write-Host "  Cache Path:     $primaryPathStr" -ForegroundColor White
:::PS::    Write-Host "  Items/Files:    $totalFilesBefore" -ForegroundColor White
:::PS::    Write-Host "  Directories:    $totalDirsBefore" -ForegroundColor White
:::PS::    Write-Host "  Size:           $formattedSizeBefore" -ForegroundColor White
:::PS::    Write-Host "  Service State:  $svcStateBefore ($svcName)" -ForegroundColor White
:::PS::
:::PS::    # Evaluate if cache is empty (Case 1 & Case 4)
:::PS::    $cacheIsEmpty = ($totalFilesBefore -eq 0 -and $totalDirsBefore -eq 0)
:::PS::
:::PS::    if ($cacheIsEmpty) {
:::PS::        Write-Host ''
:::PS::        Write-Host '[ CLEANUP ]' -ForegroundColor Cyan
:::PS::        Write-Host '  Delivery Optimization cache is already empty.' -ForegroundColor Yellow
:::PS::        Write-Host '  No cleanup required.' -ForegroundColor Yellow
:::PS::
:::PS::        Write-Host ''
:::PS::        Write-Host '[ SERVICE RESTORATION ]' -ForegroundColor Cyan
:::PS::        Write-Host "  $svcName service preserved in $svcStateBefore state (matching initial state)." -ForegroundColor DarkGray
:::PS::
:::PS::        Write-Host ''
:::PS::        Write-Host '[ RESULT ]' -ForegroundColor Cyan
:::PS::        Write-Host '  Overall Status:            NOTHING TO CLEAN' -ForegroundColor Yellow
:::PS::        Write-Host "  Service State Before:      $svcStateBefore" -ForegroundColor White
:::PS::        Write-Host "  Service State After:       $svcStateBefore" -ForegroundColor White
:::PS::        Write-Host '  Service Restoration:       PRESERVED (Kept as found before cleanup)' -ForegroundColor White
:::PS::        Write-Host "  Initial Cache Size:        $formattedSizeBefore" -ForegroundColor White
:::PS::        Write-Host "  Remaining Cache Size:      $formattedSizeBefore" -ForegroundColor White
:::PS::        Write-Host '  Deleted Items Count:       0' -ForegroundColor White
:::PS::        Write-Host '  Skipped / In-Use Items:    0' -ForegroundColor White
:::PS::        Write-Host '  Failed Items:              0' -ForegroundColor White
:::PS::        Write-Host '  Space Recovered:           0 Bytes' -ForegroundColor Green
:::PS::        Write-Host ''
:::PS::
:::PS::        Write-Host '===================================================' -ForegroundColor Yellow
:::PS::        Write-Host ' NOTHING TO CLEAN: Delivery Optimization cache is already empty.' -ForegroundColor Yellow
:::PS::        Write-Host '===================================================' -ForegroundColor Yellow
:::PS::        exit 0
:::PS::    }
:::PS::
:::PS::    # Service State Management
:::PS::    $svcWasRunning = ($svcStateBefore -eq 'Running')
:::PS::    $stoppedSvc = $false
:::PS::    $svcStopFailed = $false
:::PS::
:::PS::    # Invoke native cmdlet ONLY when DoSvc is RUNNING
:::PS::    $cmdletSuccess = $false
:::PS::    if ($hasCmdlet -and $svcWasRunning) {
:::PS::        Write-Host ''
:::PS::        Write-Host '[ NATIVE CLEANUP ]' -ForegroundColor Cyan
:::PS::        try {
:::PS::            Write-Host '  Executing Microsoft native Delete-DeliveryOptimizationCache cmdlet...' -ForegroundColor Cyan
:::PS::            Delete-DeliveryOptimizationCache -Force -ErrorAction Stop
:::PS::            $cmdletSuccess = $true
:::PS::            Write-Host '  Delete-DeliveryOptimizationCache executed successfully.' -ForegroundColor Green
:::PS::        } catch {
:::PS::            Write-Host "  [WARNING] Delete-DeliveryOptimizationCache encountered an issue: $_" -ForegroundColor Yellow
:::PS::        }
:::PS::    }
:::PS::
:::PS::    # If service was running, stop service temporarily for safe filesystem access if needed
:::PS::    Write-Host ''
:::PS::    Write-Host '[ SERVICE MANAGEMENT ]' -ForegroundColor Cyan
:::PS::    if ($svcWasRunning) {
:::PS::        Write-Host "  Stopping $svcName service for safe cache cleanup..." -ForegroundColor Yellow
:::PS::        try {
:::PS::            Stop-Service -Name $svcName -Force -ErrorAction Stop
:::PS::            $svc.WaitForStatus([System.ServiceProcess.ServiceControllerStatus]::Stopped, [TimeSpan]::FromSeconds(10))
:::PS::            $stoppedSvc = $true
:::PS::            Write-Host "  $svcName service stopped successfully." -ForegroundColor Green
:::PS::        } catch {
:::PS::            $svcStopFailed = $true
:::PS::            Write-Host "  [WARNING] Failed to stop $svcName service: $_" -ForegroundColor Yellow
:::PS::            Write-Host '  Proceeding with cleanup. In-use items will be skipped.' -ForegroundColor Yellow
:::PS::        }
:::PS::    } else {
:::PS::        Write-Host "  $svcName service is currently STOPPED. Keeping service stopped before cleanup." -ForegroundColor DarkGray
:::PS::    }
:::PS::
:::PS::    # Perform Cleanup
:::PS::    Write-Host ''
:::PS::    Write-Host '[ CLEANUP IN PROGRESS ]' -ForegroundColor Cyan
:::PS::
:::PS::    $deletedCount = 0
:::PS::    $skippedCount = 0
:::PS::    $failedCount  = 0
:::PS::    $recoveredTarget = [long]0
:::PS::
:::PS::    if ($validPaths.Count -gt 0) {
:::PS::        foreach ($vp in $validPaths) {
:::PS::            Write-Host "  Clearing Delivery Optimization cache files under: $vp" -ForegroundColor Cyan
:::PS::            $topItems = @(Get-ChildItem -LiteralPath $vp -Force -ErrorAction SilentlyContinue)
:::PS::            foreach ($item in $topItems) {
:::PS::                $itemSizeBytes = [long]0
:::PS::                if ($item.PSIsContainer) {
:::PS::                    $subFiles = Get-ChildItem -LiteralPath $item.FullName -Recurse -File -ErrorAction SilentlyContinue
:::PS::                    if ($subFiles) {
:::PS::                        $mSub = $subFiles | Measure-Object -Property Length -Sum
:::PS::                        if ($mSub.Sum) { $itemSizeBytes = [long]$mSub.Sum }
:::PS::                    }
:::PS::                } else {
:::PS::                    $itemSizeBytes = [long]$item.Length
:::PS::                }
:::PS::
:::PS::                try {
:::PS::                    Remove-Item -LiteralPath $item.FullName -Recurse -Force -ErrorAction Stop
:::PS::                    $deletedCount++
:::PS::                    $recoveredTarget += $itemSizeBytes
:::PS::                } catch {
:::PS::                    $skippedCount++
:::PS::                    Write-Host "  [WARNING] Skipped in-use/locked item: $($item.Name)" -ForegroundColor Yellow
:::PS::                }
:::PS::            }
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
:::PS::
:::PS::    $totalFilesAfter = 0
:::PS::    $totalDirsAfter  = 0
:::PS::    $totalBytesAfter = 0
:::PS::
:::PS::    if ($validPaths.Count -gt 0) {
:::PS::        foreach ($vp in $validPaths) {
:::PS::            $files = Get-ChildItem -LiteralPath $vp -Recurse -File -ErrorAction SilentlyContinue
:::PS::            $dirs  = Get-ChildItem -LiteralPath $vp -Recurse -Directory -ErrorAction SilentlyContinue
:::PS::            if ($files) {
:::PS::                $m = $files | Measure-Object -Property Length -Sum
:::PS::                if ($m.Sum) { $totalBytesAfter += [long]$m.Sum }
:::PS::                $totalFilesAfter += $files.Count
:::PS::            }
:::PS::            if ($dirs) { $totalDirsAfter += $dirs.Count }
:::PS::        }
:::PS::    }
:::PS::
:::PS::    $formattedSizeAfter = if ($hasCalculatedSize) { Format-Size -Bytes $totalBytesAfter } else { 'Unable to determine safely' }
:::PS::    $recoveredFormatted = if ($hasCalculatedSize) { Format-Size -Bytes $recoveredTarget } else { 'Cleared via Windows API' }
:::PS::
:::PS::    $overallStatus = 'SUCCESS'
:::PS::    if ($svcWasRunning -and -not $svcRestored) { $overallStatus = 'PARTIAL SUCCESS' }
:::PS::    if ($skippedCount -gt 0) {
:::PS::        if ($cmdletSuccess -or $deletedCount -gt 0 -or $recoveredTarget -gt 0) { $overallStatus = 'PARTIAL SUCCESS' } else { $overallStatus = 'FAILED' }
:::PS::    }
:::PS::    if (-not $cmdletSuccess -and $deletedCount -eq 0 -and $validPaths.Count -eq 0) { $overallStatus = 'FAILED' }
:::PS::
:::PS::    Write-Host ''
:::PS::    Write-Host '[ RESULT ]' -ForegroundColor Cyan
:::PS::    Write-Host "  Overall Status:            $overallStatus" -ForegroundColor $(if ($overallStatus -eq 'SUCCESS') { 'Green' } elseif ($overallStatus -eq 'PARTIAL SUCCESS') { 'Yellow' } else { 'Red' })
:::PS::    Write-Host "  Service State Before:      $svcStateBefore" -ForegroundColor White
:::PS::    Write-Host "  Service State After:       $svcStateAfter" -ForegroundColor White
:::PS::    Write-Host "  Service Restoration:       $svcRestorationResult" -ForegroundColor White
:::PS::    Write-Host "  Initial Cache Size:        $formattedSizeBefore" -ForegroundColor White
:::PS::    Write-Host "  Remaining Cache Size:      $formattedSizeAfter" -ForegroundColor White
:::PS::    Write-Host "  Deleted Items Count:       $($deletedCount + $(if ($cmdletSuccess) { 1 } else { 0 }))" -ForegroundColor White
:::PS::    Write-Host "  Skipped / In-Use Items:    $skippedCount" -ForegroundColor White
:::PS::    Write-Host "  Failed Items:              $failedCount" -ForegroundColor White
:::PS::    Write-Host "  Space Recovered:           $recoveredFormatted" -ForegroundColor Green
:::PS::    Write-Host ''
:::PS::
:::PS::    if ($overallStatus -eq 'SUCCESS') {
:::PS::        Write-Host '===================================================' -ForegroundColor Green
:::PS::        Write-Host ' SUCCESS: Delivery Optimization cache cleared.' -ForegroundColor Green
:::PS::        Write-Host " Space Recovered: $recoveredFormatted" -ForegroundColor Green
:::PS::        Write-Host '===================================================' -ForegroundColor Green
:::PS::    } elseif ($overallStatus -eq 'PARTIAL SUCCESS') {
:::PS::        Write-Host '===================================================' -ForegroundColor Yellow
:::PS::        Write-Host ' PARTIAL SUCCESS: Delivery Optimization cache cleared with warnings.' -ForegroundColor Yellow
:::PS::        Write-Host " Space Recovered: $recoveredFormatted" -ForegroundColor Yellow
:::PS::        if ($skippedCount -gt 0) { Write-Host ' Some locked or in-use items were skipped.' -ForegroundColor Yellow }
:::PS::        if ($svcWasRunning -and -not $svcRestored) { Write-Host " WARNING: $svcName service could not be restored to Running state." -ForegroundColor Yellow }
:::PS::        Write-Host '===================================================' -ForegroundColor Yellow
:::PS::    } else {
:::PS::        Write-Host '===================================================' -ForegroundColor Red
:::PS::        Write-Host ' FAILED: Delivery Optimization cache cleanup encountered errors.' -ForegroundColor Red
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
