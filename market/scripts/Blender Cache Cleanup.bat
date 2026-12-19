@echo off
setlocal EnableExtensions EnableDelayedExpansion

:: ============================================================================
:: SIBIXEL SCRIPTS - Blender Cache Cleanup
:: Utility to safely clear disposable Blender application cache files
:: ============================================================================

title Sibixel Scripts - Blender Cache Cleanup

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
    echo    Blender Cache Cleanup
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
:::PS::function Test-SafeBlenderTarget {
:::PS::    param([string]$Path)
:::PS::    if ([string]::IsNullOrWhiteSpace($Path)) { return $false }
:::PS::    try {
:::PS::        $canonical = [System.IO.Path]::GetFullPath($Path).TrimEnd('\')
:::PS::        $root = [System.IO.Path]::GetPathRoot($canonical).TrimEnd('\')
:::PS::        if ($canonical -ieq $root) { return $false }
:::PS::
:::PS::        $sysRoot = $env:SystemRoot
:::PS::        if ($sysRoot -and $canonical -ieq $sysRoot.TrimEnd('\')) { return $false }
:::PS::
:::PS::        $userProf = $env:USERPROFILE
:::PS::        if ($userProf -and $canonical -ieq $userProf.TrimEnd('\')) { return $false }
:::PS::
:::PS::        $localApp = $env:LOCALAPPDATA
:::PS::        if ($localApp -and ($canonical -ieq $localApp.TrimEnd('\') -or $canonical -ieq (Join-Path $localApp 'Blender Foundation'))) { return $false }
:::PS::
:::PS::        $roamApp = $env:APPDATA
:::PS::        if ($roamApp -and ($canonical -ieq $roamApp.TrimEnd('\') -or $canonical -ieq (Join-Path $roamApp 'Blender Foundation'))) { return $false }
:::PS::
:::PS::        # Path must be inside a Blender Foundation directory structure
:::PS::        if ($canonical -notmatch '\\Blender Foundation\\') { return $false }
:::PS::
:::PS::        # Ensure target is strictly a recognized disposable cache folder name
:::PS::        $leafName = [System.IO.Path]::GetFileName($canonical)
:::PS::        $validCacheLeafNames = @('cache', 'Cache', 'Caches', 'DiskCache', 'TempCache', 'ShaderCache')
:::PS::
:::PS::        $isMatch = $false
:::PS::        foreach ($cn in $validCacheLeafNames) {
:::PS::            if ($leafName -ieq $cn) {
:::PS::                $isMatch = $true
:::PS::                break
:::PS::            }
:::PS::        }
:::PS::
:::PS::        if (-not $isMatch) { return $false }
:::PS::
:::PS::        # Strict blacklist against critical user configuration, scripts, addons, and project folders
:::PS::        $forbiddenFolders = @('config', 'scripts', 'addons', 'presets', 'extensions', 'datafiles', 'Blender', 'Blender Foundation', 'modules', 'workspaces')
:::PS::        foreach ($ff in $forbiddenFolders) {
:::PS::            if ($leafName -ieq $ff) { return $false }
:::PS::        }
:::PS::
:::PS::        return $true
:::PS::    } catch {
:::PS::        return $false
:::PS::    }
:::PS::}
:::PS::
:::PS::function Get-DirectoryStats {
:::PS::    param([string]$Path)
:::PS::    $stats = [PSCustomObject]@{
:::PS::        Exists          = $false
:::PS::        ItemCount       = 0
:::PS::        FileCount       = 0
:::PS::        DirCount        = 0
:::PS::        TotalSizeBytes  = 0L
:::PS::    }
:::PS::
:::PS::    if (-not (Test-Path -LiteralPath $Path -ErrorAction SilentlyContinue)) {
:::PS::        return $stats
:::PS::    }
:::PS::
:::PS::    $stats.Exists = $true
:::PS::    $items = @(Get-ChildItem -LiteralPath $Path -Force -ErrorAction SilentlyContinue)
:::PS::    if ($items) {
:::PS::        $stats.ItemCount = $items.Count
:::PS::        foreach ($item in $items) {
:::PS::            if ($item.PSIsContainer) {
:::PS::                $stats.DirCount++
:::PS::                $subFiles = Get-ChildItem -LiteralPath $item.FullName -Recurse -File -Force -ErrorAction SilentlyContinue
:::PS::                if ($subFiles) {
:::PS::                    foreach ($sf in $subFiles) {
:::PS::                        $stats.TotalSizeBytes += $sf.Length
:::PS::                    }
:::PS::                }
:::PS::            } else {
:::PS::                $stats.FileCount++
:::PS::                $stats.TotalSizeBytes += $item.Length
:::PS::            }
:::PS::        }
:::PS::    }
:::PS::    return $stats
:::PS::}
:::PS::
:::PS::try {
:::PS::    Write-Host "===============================================" -ForegroundColor White
:::PS::    Write-Host "       SIBIXEL SCRIPTS - BLENDER CACHE CLEANER " -ForegroundColor White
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
:::PS::    Write-Host "  OS Version:     $osSummary" -ForegroundColor Green
:::PS::    Write-Host "  User:           $env:USERNAME" -ForegroundColor White
:::PS::    Write-Host "  Computer:       $env:COMPUTERNAME" -ForegroundColor White
:::PS::
:::PS::    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
:::PS::    $adminStr = if ($isAdmin) { 'YES' } else { 'NO' }
:::PS::    Write-Host "  Administrator:  $adminStr" -ForegroundColor $(if ($isAdmin) { 'Green' } else { 'Red' })
:::PS::
:::PS::    if (-not $isAdmin) {
:::PS::        Write-Host ''
:::PS::        Write-Host '  [ERROR] Administrative privileges are required for this operation.' -ForegroundColor Red
:::PS::        exit 1
:::PS::    }

:::PS::    # Stage 2: Candidate Target Resolution
:::PS::    $localAppData = $env:LOCALAPPDATA
:::PS::    if ([string]::IsNullOrWhiteSpace($localAppData)) {
:::PS::        $localAppData = [Environment]::GetFolderPath('LocalApplicationData')
:::PS::    }
:::PS::
:::PS::    $appData = $env:APPDATA
:::PS::    if ([string]::IsNullOrWhiteSpace($appData)) {
:::PS::        $appData = [Environment]::GetFolderPath('ApplicationData')
:::PS::    }
:::PS::
:::PS::    $candidatePaths = @(
:::PS::        (Join-Path $localAppData 'Blender Foundation\Blender\Cache'),
:::PS::        (Join-Path $localAppData 'Blender Foundation\Blender\cache'),
:::PS::        (Join-Path $appData 'Blender Foundation\Blender\Cache'),
:::PS::        (Join-Path $appData 'Blender Foundation\Blender\cache')
:::PS::    )
:::PS::
:::PS::    # Dynamically discover version-specific cache folders under LocalAppData\Blender Foundation\Blender and AppData\Blender Foundation\Blender
:::PS::    $searchRoots = @(
:::PS::        (Join-Path $localAppData 'Blender Foundation\Blender'),
:::PS::        (Join-Path $appData 'Blender Foundation\Blender')
:::PS::    )

:::PS::    foreach ($root in $searchRoots) {
:::PS::        if (Test-Path -LiteralPath $root -ErrorAction SilentlyContinue) {
:::PS::            $foundDirs = Get-ChildItem -LiteralPath $root -Recurse -Directory -Force -ErrorAction SilentlyContinue |
:::PS::                Where-Object { $_.Name -ieq 'cache' -or $_.Name -ieq 'Cache' -or $_.Name -ieq 'Caches' -or $_.Name -ieq 'DiskCache' -or $_.Name -ieq 'TempCache' }
:::PS::            if ($foundDirs) {
:::PS::                foreach ($fd in $foundDirs) {
:::PS::                    $candidatePaths += $fd.FullName
:::PS::                }
:::PS::            }
:::PS::        }
:::PS::    }
:::PS::
:::PS::    # Filter & Validate Targets
:::PS::    $validTargets = @()
:::PS::    foreach ($cp in $candidatePaths) {
:::PS::        if (Test-SafeBlenderTarget -Path $cp) {
:::PS::            $canonical = [System.IO.Path]::GetFullPath($cp)
:::PS::            if ($validTargets -notcontains $canonical) {
:::PS::                $validTargets += $canonical
:::PS::            }
:::PS::        }
:::PS::    }
:::PS::
:::PS::    # Stage 3: Analysis
:::PS::    Write-Host ''
:::PS::    Write-Host '[ BLENDER CACHE ANALYSIS ]' -ForegroundColor Cyan
:::PS::
:::PS::    $targetSummaries = @()
:::PS::    $totalItemsFound = 0
:::PS::    $totalFilesFound = 0
:::PS::    $totalDirsFound  = 0
:::PS::    $totalInitialBytes = 0L
:::PS::
:::PS::    $index = 1
:::PS::    foreach ($tPath in $validTargets) {
:::PS::        $stats = Get-DirectoryStats -Path $tPath
:::PS::        $statusStr = if (-not $stats.Exists) {
:::PS::            'Target not present'
:::PS::        } elseif ($stats.ItemCount -eq 0) {
:::PS::            'Empty'
:::PS::        } else {
:::PS::            'Items detected'
:::PS::        }
:::PS::
:::PS::        $targetSummaries += [PSCustomObject]@{
:::PS::            Index          = $index
:::PS::            Path           = $tPath
:::PS::            Stats          = $stats
:::PS::            Status         = $statusStr
:::PS::        }
:::PS::
:::PS::        Write-Host ("  Target [{0}]:     {1}" -f $index, $tPath) -ForegroundColor White
:::PS::        Write-Host ("  Status:         {0}" -f $statusStr) -ForegroundColor $(if ($statusStr -eq 'Target not present' -or $statusStr -eq 'Empty') { 'Yellow' } else { 'Green' })
:::PS::        if ($stats.Exists) {
:::PS::            Write-Host ("  Items found:    {0} (Files: {1}, Directories: {2})" -f $stats.ItemCount, $stats.FileCount, $stats.DirCount) -ForegroundColor White
:::PS::            Write-Host ("  Size:           {0}" -f (Format-Size -Bytes $stats.TotalSizeBytes)) -ForegroundColor White
:::PS::        }
:::PS::        Write-Host ''
:::PS::
:::PS::        $totalItemsFound += $stats.ItemCount
:::PS::        $totalFilesFound += $stats.FileCount
:::PS::        $totalDirsFound  += $stats.DirCount
:::PS::        $totalInitialBytes += $stats.TotalSizeBytes
:::PS::        $index++
:::PS::    }
:::PS::
:::PS::    # Stage 4: Cleanup
:::PS::    Write-Host '[ CLEANUP IN PROGRESS ]' -ForegroundColor Cyan
:::PS::    Write-Host '  Cleaning approved Blender cache locations...' -ForegroundColor White
:::PS::
:::PS::    $totalDeletedItems = 0
:::PS::    $totalSkippedItems = 0
:::PS::    $totalFailedItems  = 0
:::PS::    $totalRecoveredBytes = 0L
:::PS::
:::PS::    if ($totalItemsFound -eq 0) {
:::PS::        Write-Host '  No disposable Blender cache data found.' -ForegroundColor Yellow
:::PS::        Write-Host '  No cleanup required.' -ForegroundColor Yellow
:::PS::    } else {
:::PS::        foreach ($ts in $targetSummaries) {
:::PS::            if (-not $ts.Stats.Exists -or $ts.Stats.ItemCount -eq 0) { continue }
:::PS::
:::PS::            $tPath = $ts.Path
:::PS::            Write-Host ("  Cleaning Target [{0}]: {1}..." -f $ts.Index, $tPath) -ForegroundColor White
:::PS::
:::PS::            $children = @(Get-ChildItem -LiteralPath $tPath -Force -ErrorAction SilentlyContinue)
:::PS::            if (-not $children) { continue }
:::PS::
:::PS::            foreach ($child in $children) {
:::PS::                $childPath = $child.FullName
:::PS::                try {
:::PS::                    $childCanonical = [System.IO.Path]::GetFullPath($childPath)
:::PS::                    $parentCanonical = [System.IO.Path]::GetFullPath($tPath).TrimEnd('\') + '\'
:::PS::                    if (-not $childCanonical.StartsWith($parentCanonical, [System.StringComparison]::OrdinalIgnoreCase)) {
:::PS::                        $totalSkippedItems++
:::PS::                        continue
:::PS::                    }
:::PS::                } catch {
:::PS::                    $totalFailedItems++
:::PS::                    continue
:::PS::                }
:::PS::
:::PS::                $itemSizeBytes = 0L
:::PS::                if ($child.PSIsContainer) {
:::PS::                    $subFiles = Get-ChildItem -LiteralPath $childPath -Recurse -File -Force -ErrorAction SilentlyContinue
:::PS::                    if ($subFiles) {
:::PS::                        foreach ($sf in $subFiles) { $itemSizeBytes += $sf.Length }
:::PS::                    }
:::PS::                } else {
:::PS::                    $itemSizeBytes = $child.Length
:::PS::                }
:::PS::
:::PS::                try {
:::PS::                    Remove-Item -LiteralPath $childPath -Recurse -Force -ErrorAction Stop
:::PS::                    $totalDeletedItems++
:::PS::                    $totalRecoveredBytes += $itemSizeBytes
:::PS::                } catch {
:::PS::                    $errMsg = $_.Exception.Message
:::PS::                    if ($errMsg -match 'being used by another process' -or $errMsg -match 'locked' -or $errMsg -match 'access to the path') {
:::PS::                        $totalSkippedItems++
:::PS::                    } else {
:::PS::                        $totalFailedItems++
:::PS::                    }
:::PS::                }
:::PS::            }
:::PS::        }
:::PS::    }

:::PS::    # Stage 5: Results & Classification
:::PS::    Write-Host ''
:::PS::    Write-Host '[ RESULT ]' -ForegroundColor Cyan
:::PS::    Write-Host ("  Total Items Found:    {0}" -f $totalItemsFound) -ForegroundColor White
:::PS::    Write-Host ("  Items Deleted:        {0}" -f $totalDeletedItems) -ForegroundColor Green
:::PS::    Write-Host ("  Items Skipped/In-Use: {0}" -f $totalSkippedItems) -ForegroundColor $(if ($totalSkippedItems -gt 0) { 'Yellow' } else { 'White' })
:::PS::    Write-Host ("  Items Failed:         {0}" -f $totalFailedItems) -ForegroundColor $(if ($totalFailedItems -gt 0) { 'Red' } else { 'White' })
:::PS::    Write-Host ("  Initial Size:         {0}" -f (Format-Size -Bytes $totalInitialBytes)) -ForegroundColor White
:::PS::    Write-Host ("  Space Recovered:      {0}" -f (Format-Size -Bytes $totalRecoveredBytes)) -ForegroundColor Green
:::PS::    Write-Host ''
:::PS::
:::PS::    if ($totalItemsFound -eq 0) {
:::PS::        Write-Host "===================================================" -ForegroundColor Yellow
:::PS::        Write-Host " NOTHING TO CLEAN: No Blender cache data           " -ForegroundColor Yellow
:::PS::        Write-Host " required cleanup.                                 " -ForegroundColor Yellow
:::PS::        Write-Host "===================================================" -ForegroundColor Yellow
:::PS::        exit 0
:::PS::    } elseif ($totalDeletedItems -gt 0 -and $totalSkippedItems -eq 0 -and $totalFailedItems -eq 0) {
:::PS::        Write-Host "===================================================" -ForegroundColor Green
:::PS::        Write-Host " SUCCESS: Blender cache cleanup completed.         " -ForegroundColor Green
:::PS::        Write-Host (" Space Recovered: {0}" -f (Format-Size -Bytes $totalRecoveredBytes)) -ForegroundColor Green
:::PS::        Write-Host "===================================================" -ForegroundColor Green
:::PS::        exit 0
:::PS::    } elseif ($totalDeletedItems -gt 0) {
:::PS::        Write-Host "===================================================" -ForegroundColor Yellow
:::PS::        Write-Host " PARTIAL SUCCESS: Blender cache cleanup completed  " -ForegroundColor Yellow
:::PS::        Write-Host " with some locked or failed items.                 " -ForegroundColor Yellow
:::PS::        Write-Host (" Space Recovered: {0}" -f (Format-Size -Bytes $totalRecoveredBytes)) -ForegroundColor Yellow
:::PS::        Write-Host "===================================================" -ForegroundColor Yellow
:::PS::        exit 0
:::PS::    } else {
:::PS::        Write-Host "===================================================" -ForegroundColor Red
:::PS::        Write-Host " FAILED: Blender cache cleanup could not be        " -ForegroundColor Red
:::PS::        Write-Host " completed safely.                                 " -ForegroundColor Red
:::PS::        Write-Host "===================================================" -ForegroundColor Red
:::PS::        exit 1
:::PS::    }
:::PS::} catch {
:::PS::    Write-Host ''
:::PS::    Write-Host "===================================================" -ForegroundColor Red
:::PS::    Write-Host (" FAILED: Unexpected error during execution: {0}" -f $_.Exception.Message) -ForegroundColor Red
:::PS::    Write-Host "===================================================" -ForegroundColor Red
:::PS::    exit 1
:::PS::}
