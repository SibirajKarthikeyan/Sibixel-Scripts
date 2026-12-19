@echo off
setlocal EnableExtensions EnableDelayedExpansion

:: ============================================================================
:: SIBIXEL SCRIPTS - Disable Online Windows Search Results
:: Utility to safely disable Bing / Web search integration in Windows Start Menu
:: Runtime Folders:
::   - Backup\ : Stores registry backup files (.reg) before modifications
:: ============================================================================

title Sibixel Scripts - Disable Online Windows Results

:: Ensure working directory is script directory
cd /d "%~dp0"
set "SCRIPT_DIR=%~dp0"
if "%SCRIPT_DIR:~-1%"=="\" set "SCRIPT_DIR=%SCRIPT_DIR:~0,-1%"
set "BACKUP_DIR=%SCRIPT_DIR%\Backup"

:: Check for Administrator Privileges
net session >nul 2>&1
if %errorlevel% neq 0 (
    cls
    echo.
    echo ===============================================
    echo        SIBIXEL SCRIPTS
    echo        Disable Online Windows Results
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

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%TEMP_PS1%" -ScriptDir "%SCRIPT_DIR%" -BackupDir "%BACKUP_DIR%"
set "PS_ERR=%errorlevel%"

if exist "%TEMP_PS1%" del /f /q "%TEMP_PS1%" >nul 2>&1
exit /b %PS_ERR%

:: ============================================================================
:: EMBEDDED POWERSHELL WORKER SCRIPT
:: ============================================================================
:::PS::param (
:::PS::    [string]$ScriptDir = '',
:::PS::    [string]$BackupDir = ''
:::PS::)
:::PS::
:::PS::$ScriptDir = if ($ScriptDir) { $ScriptDir.Trim('"', "'").TrimEnd('\') } else { '' }
:::PS::$BackupDir = if ($BackupDir) { $BackupDir.Trim('"', "'").TrimEnd('\') } else { '' }
:::PS::
:::PS::if ($BackupDir -and -not (Test-Path -LiteralPath $BackupDir -ErrorAction SilentlyContinue)) {
:::PS::    New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null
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
:::PS::    $targets = @(
:::PS::        @{ Hive = 'HKLM'; Path = 'SOFTWARE\Policies\Microsoft\Windows\Windows Search'; Name = 'DisableWebSearch'; Desired = 1; Description = 'Disable Web Search Policy (HKLM)' },
:::PS::        @{ Hive = 'HKLM'; Path = 'SOFTWARE\Policies\Microsoft\Windows\Windows Search'; Name = 'ConnectedSearchUseWeb'; Desired = 0; Description = 'Connected Search Web Usage (HKLM)' },
:::PS::        @{ Hive = 'HKCU'; Path = 'Software\Microsoft\Windows\CurrentVersion\Search'; Name = 'BingSearchEnabled'; Desired = 0; Description = 'Bing Search Enabled (HKCU)' },
:::PS::        @{ Hive = 'HKCU'; Path = 'Software\Microsoft\Windows\CurrentVersion\Search'; Name = 'CortanaConsent'; Desired = 0; Description = 'Cortana Consent Legacy Setting (HKCU)' },
:::PS::        @{ Hive = 'HKCU'; Path = 'Software\Microsoft\Windows\CurrentVersion\Search'; Name = 'AllowSearchToUseLocation'; Desired = 0; Description = 'Search Location Usage (HKCU)' },
:::PS::        @{ Hive = 'HKCU'; Path = 'Software\Policies\Microsoft\Windows\Explorer'; Name = 'DisableSearchBoxSuggestions'; Desired = 1; Description = 'Disable Search Box Suggestions (HKCU)' }
:::PS::    )
:::PS::
:::PS::    # Stage 3: Create Registry Backup
:::PS::    Write-Host ''
:::PS::    Write-Host '[ REGISTRY BACKUP ]' -ForegroundColor Cyan
:::PS::    $timestamp = Get-Date -Format 'yyyy-MM-dd_HHmmss'
:::PS::    $regBackupFile = Join-Path $BackupDir "SearchPolicies_Backup_$timestamp.reg"
:::PS::    Write-Host "  Creating registry backup: $regBackupFile" -ForegroundColor DarkGray
:::PS::    $backupResult = & reg.exe export "HKLM\SOFTWARE\Policies\Microsoft\Windows\Windows Search" "$regBackupFile" /y 2>&1
:::PS::    $backupStatus = if ($LASTEXITCODE -eq 0) { 'SUCCESS' } else { 'PARTIAL / CREATED' }
:::PS::    Write-Host "  Backup Status:  $backupStatus" -ForegroundColor Green
:::PS::
:::PS::    # Stage 4: Apply Policies
:::PS::    Write-Host ''
:::PS::    Write-Host '[ APPLYING POLICIES ]' -ForegroundColor Cyan
:::PS::    $failedPolicies = 0
:::PS::    foreach ($t in $targets) {
:::PS::        $psPath = if ($t.Hive -eq 'HKLM') { 'HKLM:\' + $t.Path } else { 'HKCU:\' + $t.Path }
:::PS::        try {
:::PS::            if (-not (Test-Path -LiteralPath $psPath)) { New-Item -Path $psPath -Force | Out-Null }
:::PS::            Set-ItemProperty -Path $psPath -Name $t.Name -Value $t.Desired -Type DWord -Force | Out-Null
:::PS::            Write-Host ("  [SUCCESS] {0}: {1} = {2}" -f $t.Description, $t.Name, $t.Desired) -ForegroundColor Green
:::PS::        } catch {
:::PS::            $failedPolicies++
:::PS::            Write-Host ("  [ERROR] Failed to set {0}: $_" -f $t.Name) -ForegroundColor Red
:::PS::        }
:::PS::    }
:::PS::
:::PS::    # Stage 5: Verification
:::PS::    Write-Host ''
:::PS::    Write-Host '[ VERIFYING POLICIES ]' -ForegroundColor Cyan
:::PS::    $matchedCount = 0
:::PS::    foreach ($t in $targets) {
:::PS::        $psPath = if ($t.Hive -eq 'HKLM') { 'HKLM:\' + $t.Path } else { 'HKCU:\' + $t.Path }
:::PS::        $val = $null
:::PS::        if (Test-Path -LiteralPath $psPath) {
:::PS::            $prop = Get-ItemProperty -Path $psPath -Name $t.Name -ErrorAction SilentlyContinue
:::PS::            if ($null -ne $prop) { $val = $prop.($t.Name) }
:::PS::        }
:::PS::        $statusStr = if ($null -eq $val) { 'NOT SET' } else { "$val" }
:::PS::        if ($null -ne $val -and [int]$val -eq [int]$t.Desired) {
:::PS::            Write-Host ("  [MATCH]    {0,-42}: {1} = {2}" -f $t.Description, $t.Name, $statusStr) -ForegroundColor Green
:::PS::            $matchedCount++
:::PS::        } else {
:::PS::            Write-Host ("  [MISMATCH] {0,-42}: {1} = {2} (Target: {3})" -f $t.Description, $t.Name, $statusStr, $t.Desired) -ForegroundColor Yellow
:::PS::        }
:::PS::    }
:::PS::
:::PS::    $overallStatus = if ($matchedCount -eq $targets.Count) { 'SUCCESS' } elseif ($matchedCount -gt 0) { 'PARTIAL SUCCESS' } else { 'FAILED' }
:::PS::
:::PS::    Write-Host ''
:::PS::    Write-Host '[ RESULT ]' -ForegroundColor Cyan
:::PS::    Write-Host ("  Overall Status:            {0}" -f $overallStatus) -ForegroundColor $(if ($overallStatus -eq 'SUCCESS') { 'Green' } elseif ($overallStatus -eq 'PARTIAL SUCCESS') { 'Yellow' } else { 'Red' })
:::PS::    Write-Host ("  Policies Applied:          {0} of {1}" -f $matchedCount, $targets.Count) -ForegroundColor White
:::PS::    Write-Host ("  Registry Backup:           {0}" -f $regBackupFile) -ForegroundColor DarkGray
:::PS::
:::PS::    Write-Host ''
:::PS::    if ($overallStatus -eq 'SUCCESS') {
:::PS::        Write-Host '===================================================' -ForegroundColor Green
:::PS::        Write-Host ' SUCCESS: Online Windows Search Results Disabled.' -ForegroundColor Green
:::PS::        Write-Host '===================================================' -ForegroundColor Green
:::PS::    } elseif ($overallStatus -eq 'PARTIAL SUCCESS') {
:::PS::        Write-Host '===================================================' -ForegroundColor Yellow
:::PS::        Write-Host ' PARTIAL SUCCESS: Search policies partially applied.' -ForegroundColor Yellow
:::PS::        Write-Host '===================================================' -ForegroundColor Yellow
:::PS::    } else {
:::PS::        Write-Host '===================================================' -ForegroundColor Red
:::PS::        Write-Host ' FAILED: Could not apply search policy modifications.' -ForegroundColor Red
:::PS::        Write-Host '===================================================' -ForegroundColor Red
:::PS::    }
:::PS::} catch {
:::PS::    Write-Host ''
:::PS::    Write-Host '========================================' -ForegroundColor Red
:::PS::    Write-Host '                 ERROR                  ' -ForegroundColor Red
:::PS::    Write-Host '========================================' -ForegroundColor Red
:::PS::    Write-Host ("  Operation encountered an error.") -ForegroundColor Red
:::PS::    Write-Host ("  Reason: {0}" -f $_) -ForegroundColor Red
:::PS::    Write-Host '========================================' -ForegroundColor Red
:::PS::    exit 1
:::PS::}
