function Get-S5MergedEliteServiceNames {
    $merged = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($file in @(
        'services-elite-55.json', 'services-elite-zero.json', 'services-elite-ascend.json',
        'services-elite-pro.json', 'services-elite-ultra.json', 'services-elite-extra.json',
        'services-ultra-100.json', 'services-safe.json', 'services-aggressive.json', 'services-ultra-trim.json'
    )) {
        $path = Join-Path $script:DataRoot $file
        if (-not (Test-Path $path)) { continue }
        foreach ($n in @(Get-Content $path -Raw | ConvertFrom-Json)) {
            if ($n) { [void]$merged.Add([string]$n.Trim()) }
        }
    }
    @($merged)
}

function Invoke-S5RunBloatServicesDisableBat {
    $bat = Join-Path $script:Root 'Assets\Scripts\Updated_Services-DISABLE.bat'
    if (-not (Test-Path $bat)) {
        $bat = Join-Path $script:Root '..\Assets\Scripts\Updated_Services-DISABLE.bat'
    }
    if (-not (Test-Path $bat)) {
        Write-S5Log 'Updated_Services-DISABLE.bat not found — inline critical disable' 'WARN'
        return
    }
    Write-S5Log 'Running Updated_Services-DISABLE.bat (SysMain, DiagTrack, WSearch off)' 'OK'
    Start-Process -FilePath 'cmd.exe' -ArgumentList '/c', "`"$bat`"" -Wait -NoNewWindow -ErrorAction SilentlyContinue
}

function Disable-S5PerUserServiceInstances {
    $patterns = @(
        'CDPUserSvc*', 'WpnUserService*', 'OneSyncSvc*', 'cbdhsvc*',
        'BcastDVRUserService*', 'BluetoothUserService*', 'CaptureService_*',
        'ConsentUxUserSvc*', 'DevicePickerUserSvc*', 'DevicesFlowUserSvc*',
        'MessagingService*', 'P9RdrService*', 'PenService*', 'PrintWorkflowUserSvc*',
        'UdkUserSvc*', 'UnistoreSvc*', 'UserDataSvc*', 'webthreatdefusersvc*'
    )
    $n = 0
    Get-CimInstance Win32_Service -ErrorAction SilentlyContinue | ForEach-Object {
        foreach ($p in $patterns) {
            if ($_.Name -like $p) {
                Disable-S5Service -Name $_.Name
                $n++
                break
            }
        }
    }
    Write-S5Log "Per-user service instances disabled: $n" 'OK'
}

function Invoke-S5DisableManualRunningBloat {
    $patterns = @(
        'WSearch', 'SysMain', 'DiagTrack', 'dmwappush', 'MapsBroker', 'RetailDemo',
        'Xbl', 'Xbox', 'CDP', 'Wpn', 'OneSync', 'Fax', 'Spooler', 'PrintNotify',
        'PhoneSvc', 'MessagingService', 'WMPNetwork', 'SharedAccess', 'TabletInput',
        'WbioSrvc', 'CscService', 'PcaSvc', 'WerSvc', 'wisvc', 'WpcMon'
    )
    $n = 0
    Get-CimInstance Win32_Service -ErrorAction SilentlyContinue | ForEach-Object {
        if ($_.State -ne 'Running') { return }
        if ($_.StartMode -notmatch 'Manual|Auto') { return }
        $hit = $false
        foreach ($p in $patterns) {
            if ($_.Name -like "*$p*") { $hit = $true; break }
        }
        if (-not $hit) { return }
        Disable-S5Service -Name $_.Name
        $script:RealOptiDisabled++
        $n++
    }
    Write-S5Log "Manual/running bloat services stopped: $n" 'OK'
}

function Invoke-S5DisableAutoServicesReal {
    $protectedPath = Join-Path $script:DataRoot 'services-protected-core.json'
    $protected = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    if (Test-Path $protectedPath) {
        foreach ($n in @(Get-Content $protectedPath -Raw | ConvertFrom-Json)) {
            if ($n) { [void]$protected.Add([string]$n) }
        }
    }
    foreach ($s in @('RpcSs', 'DcomLaunch', 'LSM', 'EventLog', 'Dhcp', 'Dnscache', 'BFE', 'mpssvc', 'Themes', 'ProfSvc', 'Power', 'StateRepository', 'Winmgmt', 'Schedule', 'SamSs', 'LanmanWorkstation', 'LanmanServer', 'NSI', 'Audiosrv', 'AudioSrv', 'WinDefend', 'WdNisSvc', 'wuauserv', 'CryptSvc', 'TrustedInstaller', 'SensrSvc', 'SensorService', 'UserManager', 'BrokerInfrastructure', 'PlugPlay', 'CoreMessagingRegistrar', 'DusmSvc', 'Wcmsvc', 'WlanSvc', 'NlaSvc', 'iphlpsvc', 'netprofm', 'cbdhsvc')) {
        [void]$protected.Add($s)
    }
    $disabled = 0
    Get-CimInstance Win32_Service -ErrorAction SilentlyContinue | ForEach-Object {
        if ($protected.Contains($_.Name)) { return }
        if ($_.StartMode -notmatch 'Auto') { return }
        if ($_.Name -match '^(Rpc|Dcom|LSM|SamSs|EventLog|Dhcp|Dns|BFE|mpssvc|Theme|Prof|Power|State|Winmgmt|Sched|Defend|WdNis|Crypt|Trusted|Sensor|Sensr|Audio|Wcmsvc|Wlan|Nla|iphlp|netprof|Dusm|Broker|PlugPlay|CoreMsg|UserMgr|BITS|Spooler)') { return }
        Disable-S5Service -Name $_.Name
        $script:RealOptiDisabled++
        $disabled++
    }
    Write-S5Log "Auto-start services trimmed (non-core): $disabled" 'OK'
}

function Invoke-S5DisableDelayedAutoServicesReal {
    $disabled = 0
    Get-CimInstance Win32_Service -ErrorAction SilentlyContinue | ForEach-Object {
        if ($_.StartMode -notmatch 'Auto') { return }
        $path = "HKLM:\SYSTEM\CurrentControlSet\Services\$($_.Name)"
        if (-not (Test-Path $path)) { return }
        $delayed = (Get-ItemProperty -Path $path -Name 'DelayedAutostart' -ErrorAction SilentlyContinue).DelayedAutostart
        if ($delayed -ne 1) { return }
        if ($_.Name -match '^(Rpc|Dcom|LSM|SamSs|EventLog|Dhcp|Dns|BFE|mpssvc|Winmgmt|Crypt|Trusted|Defend|WdNis|Audio|Wcmsvc|Wlan)') { return }
        Disable-S5Service -Name $_.Name
        $script:RealOptiDisabled++
        $disabled++
    }
    Write-S5Log "Delayed-auto bloat services disabled: $disabled" 'OK'
}

function Invoke-S5Win11ProcessFeaturesOff {
    $policies = @(
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search'; Name = 'AllowCortana'; Value = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search'; Name = 'AllowSearchToUseLocation'; Value = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search'; Name = 'DisableBackoff'; Value = 1 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh'; Name = 'AllowNewsAndInterests'; Value = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent'; Name = 'DisableWindowsConsumerFeatures'; Value = 1 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Chat'; Name = 'ChatIcon'; Value = 3 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search'; Name = 'SearchboxTaskbarMode'; Value = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search'; Name = 'BingSearchEnabled'; Value = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'ShowCopilotButton'; Value = 0 }
    )
    foreach ($p in $policies) {
        Set-S5Reg -Path $p.Path -Name $p.Name -Value $p.Value -ErrorAction SilentlyContinue
    }
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' -Name 'HiberbootEnabled' -Value 0 -ErrorAction SilentlyContinue
    try {
        $cap = Get-WindowsCapability -Online -ErrorAction SilentlyContinue | Where-Object { $_.Name -match 'Windows\.Client\.WebExperience|Widgets' -and $_.State -eq 'Installed' }
        foreach ($c in $cap) {
            Remove-WindowsCapability -Online -Name $c.Name -ErrorAction SilentlyContinue | Out-Null
            Write-S5Log "Removed capability: $($c.Name)" 'OK'
        }
    } catch {
        Write-S5Log 'WebExperience capability skip (optional)' 'INFO'
    }
}

function Write-S5ProcessRealOptiReport {
    param([int]$Disabled, [int]$ProcBefore, [int]$ProcAfter, [hashtable]$Verify)
    $dir = Join-Path $script:Root 'Config'
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    @{
        disabledServices = $Disabled
        processBefore = $ProcBefore
        processAfter = $ProcAfter
        criticalServices = $Verify
        utc = (Get-Date).ToUniversalTime().ToString('o')
        note = 'Process count drops after FULL REBOOT (not Fast Startup). Do NOT run Restore services in Tutorials.'
    } | ConvertTo-Json -Depth 4 | Set-Content (Join-Path $dir 'process-real-opti-report.json') -Encoding UTF8
}

function Invoke-S5ProcessRealOpti {
    $script:RealOptiDisabled = 0
    $procBefore = (Get-Process -ErrorAction SilentlyContinue).Count
    Write-S5Log '=== 5s REAL process OPTI (hard disable — persists after reboot) ===' 'WARN'

    . (Join-Path $script:Root 'Modules\DebulkUltra-S5.ps1')
    Invoke-S5DebulkUltra

    foreach ($svc in @(
        'SysMain', 'DiagTrack', 'dmwappushservice', 'WSearch', 'MapsBroker',
        'XblAuthManager', 'XblGameSave', 'XboxGipSvc', 'XboxNetApiSvc',
        'CDPSvc', 'WpnService', 'OneSyncSvc', 'RetailDemo', 'Fax', 'Spooler',
        'WerSvc', 'PcaSvc', 'WMPNetworkSvc', 'SharedAccess', 'TabletInputService'
    )) {
        Disable-S5Service -Name $svc
        $script:RealOptiDisabled++
    }

    Invoke-S5RunBloatServicesDisableBat

    foreach ($id in @(
        '5s-svchost-omega-pack', '5s-svchost-mega-pack', '5s-svchost-extreme-pack', 'svchost-split-ram',
        'scheduled-tasks-bloat-disable', 'windows-features-trim-pack', 'disable-widgets-feed',
        'advanced-disable-search-indexing', 'service-sysmain-disable', 'telemetry-diagtrack-disable',
        'debloat-kill-processes', 'disable-background-apps', 'startup-trim-pack',
        'process-nuclear-idle-pack', 'process-extreme-idle-pack', 'services-ultra-trim-pack'
    )) {
        Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
    }

    . (Join-Path $script:Root 'Modules\ProcessTrim-S5.ps1')
    Invoke-S5StartupTrim
    Invoke-S5KillOptionalBackground
    Invoke-S5OptionalServicesTrim -Aggressive

    $names = Get-S5MergedEliteServiceNames
    foreach ($svc in $names) {
        Disable-S5Service -Name $svc
        $script:RealOptiDisabled++
    }

    Disable-S5PerUserServiceInstances
    Invoke-S5DisableManualRunningBloat
    Invoke-S5DisableAutoServicesReal
    Invoke-S5DisableDelayedAutoServicesReal
    Invoke-S5Win11ProcessFeaturesOff

    . (Join-Path $script:Root 'Modules\ScheduledTasks-S5.ps1')
    Invoke-S5DisableBloatScheduledTasks -ErrorAction SilentlyContinue | Out-Null

    Invoke-S5KillBloatProcesses

    Assert-S5CriticalBloatServicesOff

    . (Join-Path $script:Root 'Modules\ProcessNull-S5.ps1')
    try { Invoke-S5ProcessNull } catch { Write-S5Log "NULL trim partial: $_" 'WARN' }

    Assert-S5CriticalBloatServicesOff

    $verify = @{}
    foreach ($n in @('SysMain', 'DiagTrack', 'WSearch')) {
        $verify[$n] = @{
            disabled = (Test-S5ServiceDisabled -Name $n)
            running = try { (Get-Service -Name $n -ErrorAction Stop).Status -eq 'Running' } catch { $false }
        }
    }

    $procAfter = (Get-Process -ErrorAction SilentlyContinue).Count
    Write-S5ProcessRealOptiReport -Disabled $script:RealOptiDisabled -ProcBefore $procBefore -ProcAfter $procAfter -Verify $verify

    Write-S5Log "REAL OPTI: $($script:RealOptiDisabled)+ service disables (registry + sc.exe + stop)" 'OK'
    Write-S5Log "Processes now: $procAfter (before reboot). After COLD reboot expect ~45-65 idle — NOT Restore services." 'WARN'
    if ($verify['SysMain'].running -or $verify['DiagTrack'].running -or $verify['WSearch'].running) {
        Write-S5Log 'WARNING: SysMain/DiagTrack/WSearch still running — reboot required; do NOT use Tutorials > Restore services.' 'WARN'
    }
    Write-S5Log 'DO NOT click Tutorials > Restore services — that RE-ENABLES SysMain and raises processes/fans.' 'WARN'
}
