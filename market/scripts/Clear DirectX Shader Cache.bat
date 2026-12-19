@echo off
setlocal EnableExtensions EnableDelayedExpansion

:: ============================================================================
:: SIBIXEL SCRIPTS - Clear DirectX Shader Cache
:: Utility to safely clear Windows/DirectX rebuildable shader cache data
:: ============================================================================

title Sibixel Scripts - Clear DirectX Shader Cache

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
    echo    Clear DirectX Shader Cache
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
:::PS::    # Stage 1: Detect OS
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
:::PS::
:::PS::    $buildInt = [int]$build
:::PS::    $isWin11 = $buildInt -ge 22000
:::PS::    $isWin10 = ($buildInt -ge 10240 -and $buildInt -lt 22000)
:::PS::
:::PS::    $osFriendly = if ($isWin11) { 'Windows 11' } elseif ($isWin10) { 'Windows 10' } else { 'Unsupported OS' }
:::PS::    if ($displayVer) { $osFriendly += " ($displayVer)" }
:::PS::
:::PS::    $osSummary = "$osFriendly - $productName - Build: $buildFull"
:::PS::    Write-Host "  OS Version:     $osSummary" -ForegroundColor Green
:::PS::    Write-Host "  User:           $env:USERNAME" -ForegroundColor White
:::PS::    Write-Host "  Computer:       $env:COMPUTERNAME" -ForegroundColor White
:::PS::
:::PS::    if (-not $isWin10 -and -not $isWin11) {
:::PS::        Write-Host ''
:::PS::        Write-Host '  [WARNING] Operating system is not Windows 10 or Windows 11!' -ForegroundColor Red
:::PS::        Write-Host '  Cleanup will not be performed on this operating system.' -ForegroundColor Red
:::PS::        exit 0
:::PS::    }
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
:::PS::    # Stage 3: Detect DirectX Shader Cache Locations
:::PS::    $localAppData = [Environment]::GetFolderPath('LocalApplicationData')
:::PS::    if (-not $localAppData -or -not (Test-Path -LiteralPath $localAppData -ErrorAction SilentlyContinue)) {
:::PS::        $localAppData = $env:LOCALAPPDATA
:::PS::    }
:::PS::
:::PS::    $candidates = @(
:::PS::        (Join-Path $localAppData 'D3DSCache'),
:::PS::        (Join-Path $localAppData 'Microsoft\DirectX Shader Cache')
:::PS::    )
:::PS::
:::PS::    $validTargets = @()
:::PS::    foreach ($cand in $candidates) {
:::PS::        if (Test-Path -LiteralPath $cand -ErrorAction SilentlyContinue) {
:::PS::            $fullPath = [System.IO.Path]::GetFullPath($cand)
:::PS::            $norm = $fullPath.TrimEnd('\').ToLower()
:::PS::
:::PS::            $isD3D = $norm.EndsWith('\d3dscache')
:::PS::            $isDX  = $norm.EndsWith('\microsoft\directx shader cache')
:::PS::
:::PS::            if ($isD3D -or $isDX) {
:::PS::                if (-not $norm.Contains('\nvidia\') -and -not $norm.EndsWith('\temp')) {
:::PS::                    $validTargets += @{ Path = $fullPath; Name = (Split-Path $fullPath -Leaf) }
:::PS::                }
:::PS::            }
:::PS::        }
:::PS::    }
:::PS::
:::PS::    Write-Host ''
:::PS::    Write-Host '[ DIRECTX SHADER CACHE ]' -ForegroundColor Cyan
:::PS::    if ($validTargets.Count -eq 0) {
:::PS::        Write-Host '  Detected:       NO' -ForegroundColor Red
:::PS::        Write-Host '  Target Path:    DirectX shader cache location could not be safely identified.' -ForegroundColor Red
:::PS::        Write-Host ''
:::PS::        Write-Host '===================================================' -ForegroundColor Yellow
:::PS::        Write-Host ' DirectX shader cache location could not be safely identified.' -ForegroundColor Yellow
:::PS::        Write-Host ' Target directories (D3DSCache / DirectX Shader Cache)' -ForegroundColor Yellow
:::PS::        Write-Host ' were not found under %LOCALAPPDATA%.' -ForegroundColor Yellow
:::PS::        Write-Host '===================================================' -ForegroundColor Yellow
:::PS::        exit 0
:::PS::    }
:::PS::
:::PS::    # Calculate Initial Metrics
:::PS::    $totalFilesBefore = 0
:::PS::    $totalDirsBefore  = 0
:::PS::    $totalBytesBefore = 0
:::PS::
:::PS::    foreach ($vt in $validTargets) {
:::PS::        $files = Get-ChildItem -LiteralPath $vt.Path -Recurse -File -ErrorAction SilentlyContinue
:::PS::        $dirs  = Get-ChildItem -LiteralPath $vt.Path -Recurse -Directory -ErrorAction SilentlyContinue
:::PS::        if ($files) {
:::PS::            $m = $files | Measure-Object -Property Length -Sum
:::PS::            if ($m.Sum) { $totalBytesBefore += [long]$m.Sum }
:::PS::            $totalFilesBefore += $files.Count
:::PS::        }
:::PS::        if ($dirs) { $totalDirsBefore += $dirs.Count }
:::PS::    }
:::PS::
:::PS::    $formattedTotalBefore = Format-Size -Bytes $totalBytesBefore
:::PS::    Write-Host "  Targets Found:  $($validTargets.Count)" -ForegroundColor Green
:::PS::    Write-Host "  Initial Size:   $formattedTotalBefore ($totalFilesBefore files, $totalDirsBefore dirs)" -ForegroundColor White
:::PS::
:::PS::    # Stage 4: Perform Cache Cleanup
:::PS::    Write-Host ''
:::PS::    Write-Host '[ CLEANUP IN PROGRESS ]' -ForegroundColor Cyan
:::PS::
:::PS::    $deletedFilesCount = 0
:::PS::    $deletedDirsCount  = 0
:::PS::    $skippedItemsCount = 0
:::PS::    $recoveredTarget   = [long]0
:::PS::
:::PS::    foreach ($vt in $validTargets) {
:::PS::        Write-Host "  Clearing $($vt.Name) contents under: $($vt.Path)..." -ForegroundColor Cyan
:::PS::        $topLevelItems = @(Get-ChildItem -LiteralPath $vt.Path -Force -ErrorAction SilentlyContinue)
:::PS::
:::PS::        foreach ($item in $topLevelItems) {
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
:::PS::                if ($item.PSIsContainer) { $deletedDirsCount++ } else { $deletedFilesCount++ }
:::PS::                $recoveredTarget += $itemSizeBytes
:::PS::            } catch {
:::PS::                $skippedItemsCount++
:::PS::                Write-Host "  [WARNING] Skipped in-use/locked item: $($item.Name)" -ForegroundColor Yellow
:::PS::            }
:::PS::        }
:::PS::    }
:::PS::
:::PS::    # Stage 5: Calculate Final Metrics
:::PS::    $totalFilesAfter = 0
:::PS::    $totalDirsAfter  = 0
:::PS::    $totalBytesAfter = 0
:::PS::
:::PS::    foreach ($vt in $validTargets) {
:::PS::        $files = Get-ChildItem -LiteralPath $vt.Path -Recurse -File -ErrorAction SilentlyContinue
:::PS::        $dirs  = Get-ChildItem -LiteralPath $vt.Path -Recurse -Directory -ErrorAction SilentlyContinue
:::PS::        if ($files) {
:::PS::            $m = $files | Measure-Object -Property Length -Sum
:::PS::            if ($m.Sum) { $totalBytesAfter += [long]$m.Sum }
:::PS::            $totalFilesAfter += $files.Count
:::PS::        }
:::PS::        if ($dirs) { $totalDirsAfter += $dirs.Count }
:::PS::    }
:::PS::
:::PS::    $formattedTotalAfter = Format-Size -Bytes $totalBytesAfter
:::PS::    $recoveredFormatted = Format-Size -Bytes $recoveredTarget
:::PS::
:::PS::    $overallStatus = 'SUCCESS'
:::PS::    if ($skippedItemsCount -gt 0) {
:::PS::        if ($recoveredTarget -gt 0 -or ($deletedFilesCount + $deletedDirsCount) -gt 0) {
:::PS::            $overallStatus = 'PARTIAL SUCCESS'
:::PS::        } else {
:::PS::            $overallStatus = 'FAILED'
:::PS::        }
:::PS::    }
:::PS::
:::PS::    Write-Host ''
:::PS::    Write-Host '[ RESULT ]' -ForegroundColor Cyan
:::PS::    Write-Host "  Overall Status:            $overallStatus" -ForegroundColor $(if ($overallStatus -eq 'SUCCESS') { 'Green' } elseif ($overallStatus -eq 'PARTIAL SUCCESS') { 'Yellow' } else { 'Red' })
:::PS::    Write-Host "  Initial Cache Size:        $formattedTotalBefore ($totalFilesBefore files, $totalDirsBefore dirs)" -ForegroundColor White
:::PS::    Write-Host "  Remaining Cache Size:      $formattedTotalAfter ($totalFilesAfter files, $totalDirsAfter dirs)" -ForegroundColor White
:::PS::    Write-Host "  Deleted Items Count:       $($deletedFilesCount + $deletedDirsCount)" -ForegroundColor White
:::PS::    Write-Host "  Skipped / In-Use Items:    $skippedItemsCount" -ForegroundColor White
:::PS::    Write-Host "  Space Recovered:           $recoveredFormatted" -ForegroundColor Green
:::PS::    Write-Host ''
:::PS::
:::PS::    if ($overallStatus -eq 'SUCCESS') {
:::PS::        Write-Host '===================================================' -ForegroundColor Green
:::PS::        Write-Host ' SUCCESS: DirectX shader cache cleared successfully.' -ForegroundColor Green
:::PS::        Write-Host " Total Space Recovered: $recoveredFormatted" -ForegroundColor Green
:::PS::        Write-Host '===================================================' -ForegroundColor Green
:::PS::    } elseif ($overallStatus -eq 'PARTIAL SUCCESS') {
:::PS::        Write-Host '===================================================' -ForegroundColor Yellow
:::PS::        Write-Host ' PARTIAL SUCCESS: DirectX shader cache cleared with warnings.' -ForegroundColor Yellow
:::PS::        Write-Host " Total Space Recovered: $recoveredFormatted" -ForegroundColor Yellow
:::PS::        Write-Host ' Some locked or in-use shader cache files were skipped.' -ForegroundColor Yellow
:::PS::        Write-Host '===================================================' -ForegroundColor Yellow
:::PS::    } else {
:::PS::        Write-Host '===================================================' -ForegroundColor Red
:::PS::        Write-Host ' FAILED: DirectX shader cache cleanup encountered errors.' -ForegroundColor Red
:::PS::        Write-Host '===================================================' -ForegroundColor Red
:::PS::    }
:::PS::} catch {
:::PS::    Write-Host ''
:::PS::    Write-Host '========================================' -ForegroundColor Red
:::PS::    Write-Host '                 ERROR                  ' -ForegroundColor Red
:::PS::    Write-Host '========================================' -ForegroundColor Red
:::PS::    Write-Host "  Execution encountered an error." -ForegroundColor Red
:::PS::    Write-Host "  Reason: $_" -ForegroundColor Red
:::PS::    Write-Host '========================================' -ForegroundColor Red
:::PS::    exit 1
:::PS::}
