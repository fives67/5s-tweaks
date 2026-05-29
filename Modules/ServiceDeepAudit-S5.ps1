function Get-S5ProtectedServiceSet {
    $protected = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($file in @('services-protected-core.json', 'services-laptop-keep.json')) {
        $path = Join-Path $script:DataRoot $file
        if (-not (Test-Path $path)) { continue }
        foreach ($n in @(Get-Content $path -Raw | ConvertFrom-Json)) {
            if ($n) { [void]$protected.Add([string]$n.Trim()) }
        }
    }
    foreach ($s in @(
        'RpcSs', 'DcomLaunch', 'LSM', 'SamSs', 'EventLog', 'Dhcp', 'Dnscache', 'BFE', 'mpssvc',
        'Themes', 'ProfSvc', 'Power', 'StateRepository', 'Winmgmt', 'Schedule', 'LanmanWorkstation',
        'NSI', 'Audiosrv', 'AudioSrv', 'CryptSvc',
        'TrustedInstaller', 'WlanSvc', 'Wcmsvc', 'DusmSvc', 'NlaSvc', 'iphlpsvc', 'netprofm',
        'BrokerInfrastructure', 'PlugPlay', 'CoreMessagingRegistrar', 'SystemEventsBroker',
        'DispBrokerDesktopSvc', 'AppXSvc', 'ShellHWDetection', 'DsmSvc', 'FontCache', 'lmhosts',
        'NcbService', 'TextInputManagementService', 'cbdhsvc', 'camsvc', 'hidserv', 'BthHFSrv',
        'bthserv', 'DeviceInstall', 'gpsvc', 'KeyIso', 'IKEEXT', 'PolicyAgent'
    )) { [void]$protected.Add($s) }
    $protected
}

function Test-S5ServiceNameIsCore {
    param([string]$Name)
    return $Name -match '^(Rpc|Dcom|LSM|SamSs|EventLog|Dhcp|Dns|BFE|mpssvc|Theme|Prof|Power|State|Winmgmt|Sched|Crypt|Trusted|Wlan|Wcmsvc|Dusm|Nla|iphlp|netprof|Audio|UserMgr|Broker|PlugPlay|CoreMsg|DispBroker|AppX|ShellHW|Dsm|FontCache|lmhosts|Ncb|TextInput|hidserv|Bth|bthserv|DeviceInstall|gpsvc|KeyIso|IKEEXT|PolicyAgent|nsi|LanmanWorkstation)'
}

function Invoke-S5ServiceDeepAudit {
    param([switch]$LaptopOnly, [switch]$Aggressive)

    $sys = Get-S5SystemProfile
    if ($LaptopOnly -and -not $sys.IsLaptop) {
        Write-S5Log 'Service deep audit: desktop — using standard aggressive trim' 'INFO'
    }

    Write-S5Log '=== 5s SERVICE DEEP AUDIT (disable useless on YOUR PC) ===' 'WARN'
    $protected = Get-S5ProtectedServiceSet
    $bloat = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)

    $bloatPath = Join-Path $script:DataRoot 'services-laptop-bloat.json'
    if (Test-Path $bloatPath) {
        foreach ($n in @(Get-Content $bloatPath -Raw | ConvertFrom-Json)) {
            if ($n) { [void]$bloat.Add([string]$n.Trim()) }
        }
    }
    foreach ($file in @(
        'services-elite-55.json', 'services-elite-zero.json', 'services-aggressive.json',
        'services-ultra-trim.json', 'services-ultra-100.json', 'services-safe.json'
    )) {
        $p = Join-Path $script:DataRoot $file
        if (-not (Test-Path $p)) { continue }
        foreach ($n in @(Get-Content $p -Raw | ConvertFrom-Json)) {
            if ($n) { [void]$bloat.Add([string]$n.Trim()) }
        }
    }

    $disabled = [System.Collections.Generic.List[string]]::new()
    $skipped = [System.Collections.Generic.List[string]]::new()

    Get-CimInstance Win32_Service -ErrorAction SilentlyContinue | ForEach-Object {
        $name = $_.Name
        if ($protected.Contains($name) -or (Test-S5ServiceNameIsCore -Name $name)) {
            [void]$skipped.Add($name)
            return
        }

        $shouldDisable = $false
        if ($bloat.Contains($name)) { $shouldDisable = $true }
        elseif ($Aggressive -and $_.StartMode -match 'Auto|Manual') {
            if ($name -match 'UserSvc|CDP|Wpn|OneSync|Xbox|Xbl|Diag|dmw|WSearch|Maps|Fax|Spool|Retail|Phone|Messaging|WMP|Wer|Pca|Wbio|Csc|SCard|SNMP|Remote|HomeGroup|Wallet|MixedReality|GraphicsPerf|FrameServer|HP|Dell|Lenovo|ASUS|Armoury|Alienware|Surface|Intel.*Svc|RstMw|WaaS|Uso|DoSvc|BITS|edge|Edge|InstallService|WSService|ClipSVC|VacSvc|WarpJIT|Wdi|WebClient|Wec|WMan|wmiAp|PrintNotify|Workflow|Capture|ConsentUx|DevicePicker|DevicesFlow|Unistore|UserData|webthreat|Bcast|PenService|P9Rdr|Udk|Defend|WdNis|SecurityHealth|SysMain|DoSvc|wuauserv|UsoSvc|WaaSMedic') {
                $shouldDisable = $true
            }
        }
        elseif ($sys.IsLaptop -and $_.StartMode -match 'Auto|Manual' -and $_.State -eq 'Running') {
            if ($name -match 'UserSvc|CDP|Wpn|OneSync|Xbox|Xbl|Diag|dmw|WSearch|Maps|Fax|Spool|Retail|Phone|Messaging|WMP|Wer|Pca|Wbio|Csc|SCard|SNMP|Remote|HomeGroup|Wallet|MixedReality|GraphicsPerf|FrameServer|HP|Dell|Lenovo|ASUS|Armoury|Alienware|Surface|Intel.*Svc|RstMw|WaaS|Uso|DoSvc|BITS|edge|Edge|InstallService|WSService|ClipSVC|VacSvc|WarpJIT|Wdi|WebClient|Wec|WMan|wmiAp|PrintNotify|Workflow|Capture|ConsentUx|DevicePicker|DevicesFlow|Unistore|UserData|webthreat|Bcast|PenService|P9Rdr|Udk') {
                $shouldDisable = $true
            }
        }

        if (-not $shouldDisable) { return }

        Disable-S5Service -Name $name
        $disabled.Add($name)
    }

    $dir = Join-Path $script:Root 'Config'
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    @{
        laptop = $sys.IsLaptop
        hostname = $env:COMPUTERNAME
        disabledCount = $disabled.Count
        disabled = @($disabled | Select-Object -First 400)
        skippedProtected = $skipped.Count
        utc = (Get-Date).ToUniversalTime().ToString('o')
        note = 'Open services.msc to verify. Reboot for lowest process count.'
    } | ConvertTo-Json -Depth 4 | Set-Content (Join-Path $dir 'service-deep-audit.json') -Encoding UTF8

    Write-S5Log "SERVICE DEEP AUDIT: $($disabled.Count) services hard-disabled on $($env:COMPUTERNAME)" 'OK'
    Write-S5Log "Report: Config\service-deep-audit.json" 'INFO'
    return $disabled.Count
}

function Register-S5BloatGuardLogonTask {
    $taskName = '5sTweaksBloatGuard'
    $scriptPath = Join-Path $script:Root 'Assets\Scripts\5s-bloat-guard.ps1'
    if (-not (Test-Path $scriptPath)) { return }
    try {
        $action = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$scriptPath`""
        $trigger = New-ScheduledTaskTrigger -AtLogOn
        $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable
        Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger -Settings $settings -Force -ErrorAction Stop | Out-Null
        Write-S5Log 'Bloat guard logon task registered (re-disables SysMain/WSearch if Windows turns them on)' 'OK'
    } catch {
        Write-S5Log "Bloat guard task skip: $_" 'WARN'
    }
}
