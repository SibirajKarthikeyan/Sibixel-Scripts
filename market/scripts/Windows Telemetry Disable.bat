@echo off
setlocal EnableExtensions EnableDelayedExpansion

:: ============================================================================
:: SIBIXEL SCRIPTS - Windows Telemetry Disable
:: Utility to safely disable Windows 10/11 telemetry and diagnostic collection
:: ============================================================================

title Sibixel Scripts - Windows Telemetry Disable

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
    echo    Windows Telemetry Disable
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
:::PS::try {
:::PS::    Write-Host "===============================================" -ForegroundColor White
:::PS::    Write-Host "       SIBIXEL SCRIPTS - WINDOWS TELEMETRY     " -ForegroundColor White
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
:::PS::
:::PS::    if (-not $isWin10 -and -not $isWin11) {
:::PS::        Write-Host ''
:::PS::        Write-Host '  [WARNING] Operating system is not Windows 10 or Windows 11!' -ForegroundColor Red
:::PS::        Write-Host '  Configuration will not be performed on this operating system.' -ForegroundColor Red
:::PS::        exit 0
:::PS::    }
:::PS::
:::PS::    # Define Telemetry Settings Targets
:::PS::    $telemetrySettings = @(
:::PS::        @{
:::PS::            Id          = 'AllowTelemetry'
:::PS::            Name        = 'Allow Telemetry Policy (Diagnostic Data)'
:::PS::            Type        = 'Registry'
:::PS::            Key         = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection'
:::PS::            ValueName   = 'AllowTelemetry'
:::PS::            ValueType   = 'DWord'
:::PS::            TargetVal   = 0
:::PS::        },
:::PS::        @{
:::PS::            Id          = 'AITEnable'
:::PS::            Name        = 'Application Telemetry (AIT)'
:::PS::            Type        = 'Registry'
:::PS::            Key         = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppCompat'
:::PS::            ValueName   = 'AITEnable'
:::PS::            ValueType   = 'DWord'
:::PS::            TargetVal   = 0
:::PS::        },
:::PS::        @{
:::PS::            Id          = 'DisableInventory'
:::PS::            Name        = 'Inventory Collector'
:::PS::            Type        = 'Registry'
:::PS::            Key         = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppCompat'
:::PS::            ValueName   = 'DisableInventory'
:::PS::            ValueType   = 'DWord'
:::PS::            TargetVal   = 1
:::PS::        },
:::PS::        @{
:::PS::            Id          = 'DoNotShowFeedback'
:::PS::            Name        = 'Feedback Notifications'
:::PS::            Type        = 'Registry'
:::PS::            Key         = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection'
:::PS::            ValueName   = 'DoNotShowFeedbackNotifications'
:::PS::            ValueType   = 'DWord'
:::PS::            TargetVal   = 1
:::PS::        },
:::PS::        @{
:::PS::            Id          = 'DisableTailored'
:::PS::            Name        = 'Tailored Experiences with Diagnostic Data'
:::PS::            Type        = 'Registry'
:::PS::            Key         = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent'
:::PS::            ValueName   = 'DisableTailoredExperiencesWithDiagnosticData'
:::PS::            ValueType   = 'DWord'
:::PS::            TargetVal   = 1
:::PS::        },
:::PS::        @{
:::PS::            Id          = 'DiagTrackSvc'
:::PS::            Name        = 'Connected User Experiences Service (DiagTrack)'
:::PS::            Type        = 'Service'
:::PS::            ServiceName = 'DiagTrack'
:::PS::            TargetStart = 'Disabled'
:::PS::        }
:::PS::    )
:::PS::
:::PS::    # Stage 2: Analysis of Current Telemetry State
:::PS::    Write-Host ''
:::PS::    Write-Host '[ TELEMETRY CONFIGURATION ]' -ForegroundColor Cyan
:::PS::
:::PS::    $analysisResults = @()

:::PS::    foreach ($setting in $telemetrySettings) {
:::PS::        $currentState = 'Unknown'
:::PS::        $isAlreadyDisabled = $false
:::PS::        $isNotApplicable = $false

:::PS::        if ($setting.Type -eq 'Registry') {
:::PS::            if (Test-Path -Path $setting.Key -ErrorAction SilentlyContinue) {
:::PS::                $prop = Get-ItemProperty -Path $setting.Key -Name $setting.ValueName -ErrorAction SilentlyContinue
:::PS::                if ($null -ne $prop -and $null -ne $prop.$($setting.ValueName)) {
:::PS::                    $val = $prop.$($setting.ValueName)
:::PS::                    if ($val -eq $setting.TargetVal) {
:::PS::                        $currentState = 'Disabled'
:::PS::                        $isAlreadyDisabled = $true
:::PS::                    } else {
:::PS::                        $currentState = "Enabled (Value: $val)"
:::PS::                    }
:::PS::                } else {
:::PS::                    $currentState = 'Not Configured'
:::PS::                }
:::PS::            } else {
:::PS::                $currentState = 'Not Configured'
:::PS::            }
:::PS::        } elseif ($setting.Type -eq 'Service') {
:::PS::            $svc = Get-Service -Name $setting.ServiceName -ErrorAction SilentlyContinue
:::PS::            if (-not $svc) {
:::PS::                $currentState = 'Not Applicable'
:::PS::                $isNotApplicable = $true
:::PS::            } else {
:::PS::                if ($svc.StartType -eq 'Disabled') {
:::PS::                    $currentState = 'Disabled'
:::PS::                    $isAlreadyDisabled = $true
:::PS::                } else {
:::PS::                    $currentState = "Enabled ($($svc.StartType))"
:::PS::                }
:::PS::            }
:::PS::        }
:::PS::
:::PS::        $analysisResults += [PSCustomObject]@{
:::PS::            Setting           = $setting
:::PS::            CurrentState      = $currentState
:::PS::            IsAlreadyDisabled = $isAlreadyDisabled
:::PS::            IsNotApplicable   = $isNotApplicable
:::PS::        }

:::PS::        Write-Host ("  Setting:        {0}" -f $setting.Name) -ForegroundColor White
:::PS::        Write-Host ("  Current State:  {0}" -f $currentState) -ForegroundColor $(if ($isAlreadyDisabled) { 'Green' } elseif ($isNotApplicable) { 'Yellow' } else { 'Yellow' })
:::PS::        Write-Host ("  Target State:   Disabled") -ForegroundColor Cyan
:::PS::        Write-Host ''
:::PS::    }

:::PS::    # Stage 3: Applying Telemetry Settings & Post-Verification
:::PS::    Write-Host '[ APPLYING TELEMETRY SETTINGS ]' -ForegroundColor Cyan
:::PS::    Write-Host ''

:::PS::    $successCount     = 0
:::PS::    $alreadyCount     = 0
:::PS::    $failedCount      = 0
:::PS::    $notAppCount      = 0

:::PS::    foreach ($item in $analysisResults) {
:::PS::        $setting = $item.Setting
:::PS::        Write-Host ("  Setting: {0}" -f $setting.Name) -ForegroundColor White

:::PS::        if ($item.IsNotApplicable) {
:::PS::            Write-Host '  Action:  Skipping (Not Applicable)' -ForegroundColor Yellow
:::PS::            Write-Host '  Result:  NOT APPLICABLE' -ForegroundColor Yellow
:::PS::            Write-Host '  Verify:  N/A' -ForegroundColor Yellow
:::PS::            Write-Host ''
:::PS::            $notAppCount++
:::PS::            continue
:::PS::        }

:::PS::        if ($item.IsAlreadyDisabled) {
:::PS::            Write-Host '  Action:  Skipping (Already Disabled)' -ForegroundColor Green
:::PS::            Write-Host '  Result:  ALREADY DISABLED' -ForegroundColor Green
:::PS::            Write-Host '  Verify:  DISABLED' -ForegroundColor Green
:::PS::            Write-Host ''
:::PS::            $alreadyCount++
:::PS::            continue
:::PS::        }

:::PS::        # Apply setting
:::PS::        $opSuccess = $false
:::PS::        $errMsg = ''

:::PS::        if ($setting.Type -eq 'Registry') {
:::PS::            try {
:::PS::                if (-not (Test-Path -Path $setting.Key -ErrorAction SilentlyContinue)) {
:::PS::                    New-Item -Path $setting.Key -Force -ErrorAction Stop | Out-Null
:::PS::                }
:::PS::                Set-ItemProperty -Path $setting.Key -Name $setting.ValueName -Value $setting.TargetVal -Type $setting.ValueType -Force -ErrorAction Stop
:::PS::
:::PS::                # Post-change verification read
:::PS::                $verifyProp = Get-ItemProperty -Path $setting.Key -Name $setting.ValueName -ErrorAction SilentlyContinue
:::PS::                if ($null -ne $verifyProp -and $verifyProp.$($setting.ValueName) -eq $setting.TargetVal) {
:::PS::                    $opSuccess = $true
:::PS::                } else {
:::PS::                    $errMsg = 'Verification read failed: value did not match target.'
:::PS::                }
:::PS::            } catch {
:::PS::                $errMsg = $_.Exception.Message
:::PS::            }
:::PS::        } elseif ($setting.Type -eq 'Service') {
:::PS::            try {
:::PS::                Set-Service -Name $setting.ServiceName -StartupType Disabled -ErrorAction Stop
:::PS::                $svc = Get-Service -Name $setting.ServiceName -ErrorAction SilentlyContinue
:::PS::                if ($svc -and $svc.Status -eq 'Running') {
:::PS::                    Stop-Service -Name $setting.ServiceName -NoWait -ErrorAction SilentlyContinue
:::PS::                }
:::PS::
:::PS::                # Post-change verification read
:::PS::                $verifySvc = Get-Service -Name $setting.ServiceName -ErrorAction SilentlyContinue
:::PS::                if ($verifySvc -and $verifySvc.StartType -eq 'Disabled') {
:::PS::                    $opSuccess = $true
:::PS::                } else {
:::PS::                    $errMsg = 'Verification read failed: service startup type is not Disabled.'
:::PS::                }
:::PS::            } catch {
:::PS::                $errMsg = $_.Exception.Message
:::PS::            }
:::PS::        }

:::PS::        if ($opSuccess) {
:::PS::            Write-Host '  Action:  Applied telemetry disable setting' -ForegroundColor White
:::PS::            Write-Host '  Result:  SUCCESS' -ForegroundColor Green
:::PS::            Write-Host '  Verify:  DISABLED' -ForegroundColor Green
:::PS::            $successCount++
:::PS::        } else {
:::PS::            Write-Host ("  Action:  Failed to apply ({0})" -f $errMsg) -ForegroundColor Red
:::PS::            Write-Host '  Result:  FAILED' -ForegroundColor Red
:::PS::            Write-Host '  Verify:  FAILED' -ForegroundColor Red
:::PS::            $failedCount++
:::PS::        }
:::PS::        Write-Host ''
:::PS::    }

:::PS::    # Stage 4: Summary & Banner
:::PS::    $totalProcessed = $telemetrySettings.Count
:::PS::    Write-Host '[ RESULT ]' -ForegroundColor Cyan
:::PS::    Write-Host ("  Settings Processed:    {0}" -f $totalProcessed) -ForegroundColor White
:::PS::    Write-Host ("  Successfully Disabled: {0}" -f $successCount) -ForegroundColor Green
:::PS::    Write-Host ("  Already Disabled:      {0}" -f $alreadyCount) -ForegroundColor Green
:::PS::    Write-Host ("  Failed:                {0}" -f $failedCount) -ForegroundColor $(if ($failedCount -gt 0) { 'Red' } else { 'White' })
:::PS::    Write-Host ("  Not Applicable:        {0}" -f $notAppCount) -ForegroundColor $(if ($notAppCount -gt 0) { 'Yellow' } else { 'White' })
:::PS::    Write-Host ''

:::PS::    $applicableTotal = $totalProcessed - $notAppCount
:::PS::    $correctTotal    = $successCount + $alreadyCount

:::PS::    if ($applicableTotal -gt 0 -and $correctTotal -eq $applicableTotal) {
:::PS::        if ($successCount -gt 0) {
:::PS::            Write-Host "===================================================" -ForegroundColor Green
:::PS::            Write-Host " SUCCESS: Windows telemetry configuration updated." -ForegroundColor Green
:::PS::            Write-Host "===================================================" -ForegroundColor Green
:::PS::            exit 0
:::PS::        } else {
:::PS::            Write-Host "===================================================" -ForegroundColor Yellow
:::PS::            Write-Host " NOTHING TO CHANGE: All telemetry settings are"     -ForegroundColor Yellow
:::PS::            Write-Host " already disabled."                                 -ForegroundColor Yellow
:::PS::            Write-Host "===================================================" -ForegroundColor Yellow
:::PS::            exit 0
:::PS::        }
:::PS::    } elseif ($successCount -gt 0 -and $failedCount -gt 0) {
:::PS::        Write-Host "===================================================" -ForegroundColor Yellow
:::PS::        Write-Host " PARTIAL SUCCESS: Telemetry configuration updated  " -ForegroundColor Yellow
:::PS::        Write-Host " with warnings."                                     -ForegroundColor Yellow
:::PS::        Write-Host "===================================================" -ForegroundColor Yellow
:::PS::        exit 0
:::PS::    } else {
:::PS::        Write-Host "===================================================" -ForegroundColor Red
:::PS::        Write-Host " FAILED: Windows telemetry configuration could not " -ForegroundColor Red
:::PS::        Write-Host " be completed safely."                               -ForegroundColor Red
:::PS::        Write-Host "===================================================" -ForegroundColor Red
:::PS::        exit 1
:::PS::    }
:::PS::} catch {
:::PS::    Write-Host ''
:::PS::    Write-Host '[ ERROR ]' -ForegroundColor Red
:::PS::    Write-Host ("  Component: Main Worker Loop") -ForegroundColor Red
:::PS::    Write-Host ("  Message:   {0}" -f $_.Exception.Message) -ForegroundColor Red
:::PS::    Write-Host ''
:::PS::    Write-Host "===================================================" -ForegroundColor Red
:::PS::    Write-Host " FAILED: Unexpected runtime error during execution." -ForegroundColor Red
:::PS::    Write-Host "===================================================" -ForegroundColor Red
:::PS::    exit 1
:::PS::}
