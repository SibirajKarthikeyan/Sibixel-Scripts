@echo off
setlocal EnableExtensions EnableDelayedExpansion

:: ============================================================================
:: SIBIXEL SCRIPTS - SYSTEM CLEANER
:: Delete Temp and Prefetch (One-Click Direct Cleanup Utility)
:: ============================================================================

title Sibixel Scripts - System Cleaner

:: Ensure working directory is script directory without trailing backslash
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
    echo     Delete Temp and Prefetch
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
:::PS::param(
:::PS::    [string]$ScriptDir
:::PS::)
:::PS::
:::PS::$ScriptDir = if ($ScriptDir) { $ScriptDir.Trim('"', "'").TrimEnd('\') } else { '' }
:::PS::
:::PS::function Format-Size {
:::PS::    param([long]$Bytes)
:::PS::    if ($Bytes -ge 1GB) {
:::PS::        return ('{0:N2} GB' -f ($Bytes / 1GB))
:::PS::    } elseif ($Bytes -ge 1MB) {
:::PS::        return ('{0:N2} MB' -f ($Bytes / 1MB))
:::PS::    } elseif ($Bytes -ge 1KB) {
:::PS::        return ('{0:N2} KB' -f ($Bytes / 1KB))
:::PS::    } else {
:::PS::        return "$Bytes Bytes"
:::PS::    }
:::PS::}
:::PS::
:::PS::try {
:::PS::    Write-Host "===============================================" -ForegroundColor White
:::PS::    Write-Host "       SIBIXEL SCRIPTS - SYSTEM CLEANER        " -ForegroundColor White
:::PS::    Write-Host "===============================================" -ForegroundColor White
:::PS::    Write-Host ""
:::PS::
:::PS::    # Stage 1: Detect OS & Environment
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
:::PS::    $buildFull = if ($ubr) { "$build.$($ubr)" } else { "$build" }
:::PS::
:::PS::    $buildInt = [int]$build
:::PS::    $isWin11 = $buildInt -ge 22000
:::PS::    $isWin10 = ($buildInt -ge 10240 -and $buildInt -lt 22000)
:::PS::
:::PS::    $osFriendly = if ($isWin11) { 'Windows 11' } elseif ($isWin10) { 'Windows 10' } else { 'Unsupported OS' }
:::PS::    if ($displayVer) { $osFriendly += " ($displayVer)" }
:::PS::
:::PS::    $osSummary = "$osFriendly - $productName - Build: $buildFull"
:::PS::    Write-Host "  Windows version: $osSummary" -ForegroundColor Green
:::PS::    Write-Host "  User:            $env:USERNAME" -ForegroundColor White
:::PS::    Write-Host "  Computer:        $env:COMPUTERNAME" -ForegroundColor White
:::PS::
:::PS::    # Stage 2: Admin Rights Verification
:::PS::    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
:::PS::    $adminStr = if ($isAdmin) { 'YES' } else { 'NO' }
:::PS::    Write-Host "  Administrator:   $adminStr" -ForegroundColor $(if ($isAdmin) { 'Green' } else { 'Red' })
:::PS::
:::PS::    if (-not $isAdmin) {
:::PS::        Write-Host ''
:::PS::        Write-Host '  [ERROR] Administrative privileges are required for this operation.' -ForegroundColor Red
:::PS::        exit 1
:::PS::    }
:::PS::
:::PS::    # Stage 3: Flush DNS Cache
:::PS::    Write-Host ''
:::PS::    Write-Host '[ DNS CACHE ]' -ForegroundColor Cyan
:::PS::    Write-Host '  Flushing DNS resolver cache...' -ForegroundColor White
:::PS::    $dnsStatus = 'SUCCESS'
:::PS::try {
:::PS::    $dnsResult = & ipconfig /flushdns 2>&1
:::PS::    if ($LASTEXITCODE -eq 0) {
:::PS::        $dnsStatus = 'SUCCESS'
:::PS::        Write-Host '  Status:         SUCCESS' -ForegroundColor Green
:::PS::    } else {
:::PS::        $dnsStatus = 'FAILED'
:::PS::        Write-Host "  Status:         FAILED (Exit code: $LASTEXITCODE)" -ForegroundColor Red
:::PS::    }
:::PS::} catch {
:::PS::    $dnsStatus = 'FAILED'
:::PS::    Write-Host "  Status:         FAILED (Reason: $_)" -ForegroundColor Red
:::PS::}
:::PS::
:::PS::    # Stage 4: Robust Target Directory Resolution & Validation
:::PS::    $sysRoot = $env:SystemRoot
:::PS::    if ([string]::IsNullOrWhiteSpace($sysRoot)) {
:::PS::        $sysRoot = [Environment]::GetEnvironmentVariable('SystemRoot', [System.EnvironmentVariableTarget]::Machine)
:::PS::    }
:::PS::    if ([string]::IsNullOrWhiteSpace($sysRoot)) {
:::PS::        throw 'Windows SystemRoot could not be resolved safely.'
:::PS::    }
:::PS::    $sysRoot = $sysRoot.Trim('"', "'").TrimEnd('\')
:::PS::
:::PS::    $winTempTarget  = [System.IO.Path]::Combine($sysRoot, 'Temp')
:::PS::    $prefetchTarget = [System.IO.Path]::Combine($sysRoot, 'Prefetch')
:::PS::
:::PS::    $userLocalApp = [Environment]::GetFolderPath('LocalApplicationData')
:::PS::    if ([string]::IsNullOrWhiteSpace($userLocalApp) -or -not (Test-Path -LiteralPath $userLocalApp -ErrorAction SilentlyContinue)) {
:::PS::        $userLocalApp = $env:LOCALAPPDATA
:::PS::    }
:::PS::    $userTempTarget = if ($userLocalApp) { [System.IO.Path]::Combine($userLocalApp.Trim('"', "'").TrimEnd('\'), 'Temp') } else { $env:TEMP }
:::PS::    if ([string]::IsNullOrWhiteSpace($userTempTarget)) {
:::PS::        throw 'User Temp directory could not be resolved safely.'
:::PS::    }
:::PS::    $userTempTarget = $userTempTarget.Trim('"', "'").TrimEnd('\')
:::PS::
:::PS::    # Canonicalize and whitelist approved cleanup target directories
:::PS::    $approvedTargets = @(
:::PS::        [System.IO.Path]::GetFullPath($winTempTarget),
:::PS::        [System.IO.Path]::GetFullPath($userTempTarget),
:::PS::        [System.IO.Path]::GetFullPath($prefetchTarget)
:::PS::    )
:::PS::
:::PS::    $targets = @(
:::PS::        @{ Key = 'WINDOWS TEMP'; Name = 'Windows Temp'; Path = $winTempTarget },
:::PS::        @{ Key = 'USER TEMP';    Name = 'User Temp';    Path = $userTempTarget },
:::PS::        @{ Key = 'PREFETCH';     Name = 'Windows Prefetch'; Path = $prefetchTarget }
:::PS::    )
:::PS::
:::PS::    $overallDeletedFiles = 0
:::PS::    $overallDeletedDirs  = 0
:::PS::    $overallSkippedCount = 0
:::PS::    $overallFailedCount  = 0
:::PS::    $overallRecovered    = 0
:::PS::
:::PS::    foreach ($t in $targets) {
:::PS::        Write-Host ''
:::PS::        Write-Host ("[{0}]" -f $t.Key) -ForegroundColor Cyan
:::PS::        Write-Host ("  Target:         {0}" -f $t.Path) -ForegroundColor DarkGray
:::PS::
:::PS::        $canonicalTarget = [System.IO.Path]::GetFullPath($t.Path)
:::PS::        if (-not ($approvedTargets -contains $canonicalTarget)) {
:::PS::            Write-Host '  Status:         Target path validation failed (Not in whitelist).' -ForegroundColor Red
:::PS::            $overallFailedCount++
:::PS::            continue
:::PS::        }
:::PS::
:::PS::        $folderExists = (Test-Path -LiteralPath $t.Path -ErrorAction SilentlyContinue) -or ([System.IO.Directory]::Exists($t.Path))
:::PS::        if (-not $folderExists) {
:::PS::            Write-Host '  Status:         Target folder not found.' -ForegroundColor Yellow
:::PS::            continue
:::PS::        }
:::PS::
:::PS::        $topItems = @(Get-ChildItem -LiteralPath $t.Path -Force -ErrorAction SilentlyContinue)
:::PS::        $filesFoundCount = $topItems.Count
:::PS::
:::PS::        $deletedFiles = 0
:::PS::        $deletedDirs  = 0
:::PS::        $skippedFiles = 0
:::PS::        $failedFiles  = 0
:::PS::        $recoveredTarget = [long]0
:::PS::
:::PS::        foreach ($item in $topItems) {
:::PS::            # Calculate item size prior to deletion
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
:::PS::                if ($item.PSIsContainer) { $deletedDirs++ } else { $deletedFiles++ }
:::PS::                $recoveredTarget += $itemSizeBytes
:::PS::            } catch {
:::PS::                $skippedFiles++
:::PS::            }
:::PS::        }
:::PS::
:::PS::        $recTargetStr = Format-Size -Bytes $recoveredTarget
:::PS::
:::PS::        Write-Host ("  Files found:    {0}" -f $filesFoundCount) -ForegroundColor White
:::PS::        Write-Host ("  Files deleted:  {0}" -f ($deletedFiles + $deletedDirs)) -ForegroundColor Green
:::PS::        Write-Host ("  Files skipped:  {0} (locked / in-use)" -f $skippedFiles) -ForegroundColor $(if ($skippedFiles -gt 0) { 'Yellow' } else { 'White' })
:::PS::        Write-Host ("  Files failed:   {0}" -f $failedFiles) -ForegroundColor $(if ($failedFiles -gt 0) { 'Red' } else { 'White' })
:::PS::        Write-Host ("  Space recovered: {0}" -f $recTargetStr) -ForegroundColor Green
:::PS::
:::PS::        $overallDeletedFiles += $deletedFiles
:::PS::        $overallDeletedDirs  += $deletedDirs
:::PS::        $overallSkippedCount += $skippedFiles
:::PS::        $overallFailedCount  += $failedFiles
:::PS::        $overallRecovered    += $recoveredTarget
:::PS::    }
:::PS::
:::PS::    $totalRecoveredStr = Format-Size -Bytes $overallRecovered
:::PS::
:::PS::    # Final Status Classification
:::PS::    $overallStatus = 'SUCCESS'
:::PS::    if ($dnsStatus -ne 'SUCCESS' -or $overallFailedCount -gt 0) {
:::PS::        if (($overallDeletedFiles + $overallDeletedDirs) -gt 0 -or $overallRecovered -gt 0) {
:::PS::            $overallStatus = 'PARTIAL SUCCESS'
:::PS::        } else {
:::PS::            $overallStatus = 'FAILED'
:::PS::        }
:::PS::    } elseif ($overallSkippedCount -gt 0) {
:::PS::        $overallStatus = 'PARTIAL SUCCESS'
:::PS::    }
:::PS::
:::PS::    Write-Host ''
:::PS::    Write-Host '[ RESULT ]' -ForegroundColor Cyan
:::PS::    Write-Host ("  Overall Status:            {0}" -f $overallStatus) -ForegroundColor $(if ($overallStatus -eq 'SUCCESS') { 'Green' } elseif ($overallStatus -eq 'PARTIAL SUCCESS') { 'Yellow' } else { 'Red' })
:::PS::    Write-Host ("  Total Items Deleted:       {0}" -f ($overallDeletedFiles + $overallDeletedDirs)) -ForegroundColor White
:::PS::    Write-Host ("  Total Items Skipped:       {0}" -f $overallSkippedCount) -ForegroundColor White
:::PS::    Write-Host ("  Total Space Recovered:     {0}" -f $totalRecoveredStr) -ForegroundColor Green
:::PS::
:::PS::    Write-Host ''
:::PS::    if ($overallStatus -eq 'SUCCESS') {
:::PS::        Write-Host '===================================================' -ForegroundColor Green
:::PS::        Write-Host ' SUCCESS: System cleanup completed successfully.' -ForegroundColor Green
:::PS::        Write-Host (" Total Space Recovered: {0}" -f $totalRecoveredStr) -ForegroundColor Green
:::PS::        Write-Host '===================================================' -ForegroundColor Green
:::PS::    } elseif ($overallStatus -eq 'PARTIAL SUCCESS') {
:::PS::        Write-Host '===================================================' -ForegroundColor Yellow
:::PS::        Write-Host ' PARTIAL SUCCESS: System cleanup completed with warnings.' -ForegroundColor Yellow
:::PS::        Write-Host (" Total Space Recovered: {0}" -f $totalRecoveredStr) -ForegroundColor Yellow
:::PS::        Write-Host ' Some locked or in-use files were skipped.' -ForegroundColor Yellow
:::PS::        Write-Host '===================================================' -ForegroundColor Yellow
:::PS::    } else {
:::PS::        Write-Host '===================================================' -ForegroundColor Red
:::PS::        Write-Host ' FAILED: System cleanup encountered errors.' -ForegroundColor Red
:::PS::        Write-Host '===================================================' -ForegroundColor Red
:::PS::    }
:::PS::} catch {
:::PS::    Write-Host ''
:::PS::    Write-Host '========================================' -ForegroundColor Red
:::PS::    Write-Host '                 ERROR                  ' -ForegroundColor Red
:::PS::    Write-Host '========================================' -ForegroundColor Red
:::PS::    Write-Host ("  Execution encountered an error.") -ForegroundColor Red
:::PS::    Write-Host ("  Reason: {0}" -f $_) -ForegroundColor Red
:::PS::    Write-Host '========================================' -ForegroundColor Red
:::PS::    exit 1
:::PS::}
