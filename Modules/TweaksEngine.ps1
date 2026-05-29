$script:Root = $global:S5Root
$script:DataRoot = $global:S5DataRoot
$script:S5AppliedRebootTweaks = [System.Collections.Generic.List[string]]::new()
$script:S5RebootRequiredIds = @(
    'vbs-disable', 'memory-integrity-disable', 'services-safe-tier', 'services-aggressive-tier',
    'service-sysmain-disable', 'advanced-disable-search-indexing', 'advanced-disable-fast-startup',
    'gpu-disable-mpo', 'background-trim-moderate', 'advanced-disable-hibernation',
    'mmcss-system-responsiveness-zero', 'advanced-disable-xbox-services'
)

function Test-S5RequiresReboot {
    param([string]$TweakId)
    if ($TweakId -in $script:S5RebootRequiredIds) { return $true }
    $t = Get-S5TweakById -Catalog (Get-S5TweakCatalog) -Id $TweakId
    if ($t -and $t.PSObject.Properties['requiresReboot'] -and $t.requiresReboot -eq $true) { return $true }
    return $false
}

function Write-S5Log {
    param([string]$Message, [string]$Level = 'INFO')
    $ts = Get-Date -Format 'HH:mm:ss'
    $line = "[$ts][$Level] $Message"
    if ($script:LogCallback) { & $script:LogCallback $line } else { Write-Host $line }
}

function Backup-S5RegistryValue {
    param([string]$Path, [string]$Name)
    $backupDir = Join-Path $script:Root 'Backups'
    if (-not (Test-Path $backupDir)) { New-Item -ItemType Directory -Path $backupDir -Force | Out-Null }
    $base = Join-Path $backupDir ("reg_{0}_{1}" -f ($Path -replace '[\\:]+', '_'), $Name)
    $file = Get-S5EncryptedPath -BasePath $base
    try {
        $val = Get-ItemProperty -Path $Path -Name $Name -ErrorAction Stop
        $payload = @{
            Path      = $Path
            Name      = $Name
            Value     = $val.$Name
            Type      = $val.PSObject.Properties[$Name].TypeNameOfValue
            BackedUp  = (Get-Date).ToString('o')
        }
        Save-S5EncryptedJson -Object $payload -Path $file
    } catch { }
}

function Set-S5Reg {
    param(
        [string]$Path,
        [string]$Name,
        $Value,
        [ValidateSet('String', 'ExpandString', 'Binary', 'DWord', 'QWord', 'MultiString')]
        [string]$Type = 'DWord',
        [switch]$Backup
    )
    if (-not (Test-Path $Path)) { New-Item -Path $Path -Force | Out-Null }
    if ($Backup) { Backup-S5RegistryValue -Path $Path -Name $Name }
    Set-ItemProperty -Path $Path -Name $Name -Value $Value -Type $Type -Force
    Write-S5Log "Registry: $Path\$Name = $Value"
}

function Disable-S5Service {
    param([string]$Name, [int]$Start = 4)
    if ([string]::IsNullOrWhiteSpace($Name)) { return }
    $wrote = $false
    foreach ($ctrl in @('CurrentControlSet', 'ControlSet001')) {
        $path = "HKLM:\SYSTEM\$ctrl\Services\$Name"
        if (-not (Test-Path $path)) { continue }
        try {
            Backup-S5RegistryValue -Path $path -Name 'Start'
            Set-ItemProperty -Path $path -Name 'Start' -Value $Start -Type DWord -Force -ErrorAction Stop
            if (Get-ItemProperty -Path $path -Name 'DelayedAutostart' -ErrorAction SilentlyContinue) {
                Set-ItemProperty -Path $path -Name 'DelayedAutostart' -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
            }
            $wrote = $true
        } catch {
            Write-S5Log "Service reg fail ${Name} ($ctrl): $_" 'WARN'
        }
    }
    try {
        $svc = Get-Service -Name $Name -ErrorAction SilentlyContinue
        if ($svc -and $svc.Status -eq 'Running') {
            Stop-Service -Name $Name -Force -ErrorAction SilentlyContinue
        }
    } catch { }
    $sc = "$env:SystemRoot\System32\sc.exe"
    $null = Start-Process -FilePath $sc -ArgumentList 'stop', $Name -Wait -NoNewWindow -ErrorAction SilentlyContinue
    $null = Start-Process -FilePath $sc -ArgumentList 'config', $Name, 'start=', 'disabled' -Wait -NoNewWindow -ErrorAction SilentlyContinue
    if ($wrote) { Write-S5Log "Service HARD disabled: $Name" }
}

function Test-S5ServiceDisabled {
    param([string]$Name)
    foreach ($ctrl in @('CurrentControlSet', 'ControlSet001')) {
        $path = "HKLM:\SYSTEM\$ctrl\Services\$Name"
        if (-not (Test-Path $path)) { continue }
        $start = (Get-ItemProperty -Path $path -Name 'Start' -ErrorAction SilentlyContinue).Start
        if ($null -ne $start -and [int]$start -ne 4) { return $false }
    }
    return $true
}

function Assert-S5CriticalBloatServicesOff {
    $critical = @(
        'SysMain', 'DiagTrack', 'dmwappushservice', 'WSearch', 'MapsBroker',
        'XblAuthManager', 'XblGameSave', 'XboxGipSvc', 'XboxNetApiSvc',
        'CDPSvc', 'WpnService', 'OneSyncSvc', 'RetailDemo', 'Fax',
        'WinDefend', 'WdNisSvc', 'Sense', 'MDCoreSvc', 'SecurityHealthService', 'wscsvc',
        'edgeupdate', 'edgeupdatem', 'FrameServer', 'FrameServerMonitor', 'CaptureService',
        'PhoneSvc', 'MessagingService', 'DoSvc', 'UsoSvc', 'WaaSMedicSvc',
        'WMPNetworkSvc', 'RemoteRegistry', 'TrkWks', 'TabletInputService', 'SharedAccess',
        'WerSvc', 'PcaSvc', 'CDPUserSvc', 'WpnUserService', 'PrintNotify', 'stisvc',
        'SCardSvr', 'WalletService', 'BcastDVRUserService', 'InstallService', 'ClipSVC'
    )
    $fixed = 0
    foreach ($n in $critical) {
        if (Test-S5ServiceDisabled -Name $n) { continue }
        Disable-S5Service -Name $n
        $fixed++
    }
    if ($fixed -gt 0) { Write-S5Log "Re-verified critical bloat services: $fixed fixed" 'WARN' }
}

function Enable-S5UltimatePerformance {
    $guid = 'e9a42b02-d5df-448d-aa00-03f14749eb61'
    powercfg -duplicatescheme $guid 2>$null | Out-Null
    $schemes = powercfg /list
    if ($schemes -match 'Ultimate Performance') {
        $match = [regex]::Match($schemes, '([a-f0-9\-]{36}).*Ultimate Performance')
        if ($match.Success) {
            powercfg /setactive $match.Groups[1].Value
            Write-S5Log 'Power plan: Ultimate Performance'
        }
    } else {
        powercfg /setactive SCHEME_MIN
        Write-S5Log 'Power plan: High performance (Ultimate not available)'
    }
}

function Set-S5HighPerformanceDesktop {
    Enable-S5UltimatePerformance
    powercfg -setacvalueindex SCHEME_CURRENT SUB_PROCESSOR PROCTHROTTLEMIN 100 2>$null | Out-Null
    powercfg -setacvalueindex SCHEME_CURRENT SUB_PROCESSOR PROCTHROTTLEMAX 100 2>$null | Out-Null
    powercfg -setacvalueindex SCHEME_CURRENT SUB_PROCESSOR CPMINCORES 100 2>$null | Out-Null
    powercfg -setactive SCHEME_CURRENT 2>$null | Out-Null
}

function Set-S5LaptopPerformancePower {
    powercfg /setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c
    powercfg -setacvalueindex SCHEME_CURRENT SUB_PROCESSOR PROCTHROTTLEMIN 80 2>$null | Out-Null
    powercfg -setdcvalueindex SCHEME_CURRENT SUB_PROCESSOR PROCTHROTTLEMIN 50 2>$null | Out-Null
    powercfg -setactive SCHEME_CURRENT 2>$null | Out-Null
    Write-S5Log 'Power plan: High performance (laptop AC/DC tuned)'
}

function Set-S5LaptopQuietPower {
    powercfg /setactive 381b4222-f694-41f0-9685-ff5bb260df2e
    powercfg -setacvalueindex SCHEME_CURRENT SUB_PROCESSOR PROCTHROTTLEMAX 85 2>$null | Out-Null
    powercfg -setacvalueindex SCHEME_CURRENT SUB_PROCESSOR PROCTHROTTLEMIN 5 2>$null | Out-Null
    powercfg -setactive SCHEME_CURRENT 2>$null | Out-Null
    Write-S5Log 'Power plan: Balanced (quiet / cooler fans)'
}

function Invoke-S5RestorePoint {
    try {
        Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore' -Name 'SystemRestorePointCreationFrequency' -Value 0 -Backup
        Enable-ComputerRestore -Drive $env:SystemDrive -ErrorAction SilentlyContinue
        Checkpoint-Computer -Description 'S5 Tweaks restore point' -RestorePointType MODIFY_SETTINGS
        Write-S5Log 'System restore point created' 'OK'
        return $true
    } catch {
        Write-S5Log "Restore point failed: $_" 'WARN'
        return $false
    }
}

function Invoke-S5TelemetryDisable {
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection' -Name 'AllowTelemetry' -Value 0 -Backup
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection' -Name 'AllowTelemetry' -Value 0 -Backup
    Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo' -Name 'Enabled' -Value 0 -Backup
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search' -Name 'AllowCortana' -Value 0 -Backup
    Disable-S5Service -Name 'DiagTrack'
    Disable-S5Service -Name 'dmwappushservice'
    [Environment]::SetEnvironmentVariable('POWERSHELL_TELEMETRY_OPTOUT', '1', 'Machine')
}

function Invoke-S5VisualPerformance {
    Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects' -Name 'VisualFXSetting' -Value 3 -Backup
    Set-S5Reg -Path 'HKCU:\Control Panel\Desktop' -Name 'DragFullWindows' -Value '0' -Type String -Backup
    Set-S5Reg -Path 'HKCU:\Control Panel\Desktop' -Name 'MenuShowDelay' -Value '0' -Type String -Backup
    Set-S5Reg -Path 'HKCU:\Control Panel\Desktop\WindowMetrics' -Name 'MinAnimate' -Value '0' -Type String -Backup
    Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' -Name 'TaskbarAnimations' -Value 0 -Backup
    Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' -Name 'ListviewAlphaSelect' -Value 0 -Backup
    Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\DWM' -Name 'EnableAeroPeek' -Value 0 -Backup
    Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search' -Name 'SearchboxTaskbarMode' -Value 0 -Backup
    Set-ItemProperty -Path 'HKCU:\Control Panel\Desktop' -Name 'UserPreferencesMask' -Type Binary -Value ([byte[]](144, 18, 3, 128, 16, 0, 0, 0)) -Force
}

function Invoke-S5GameModeAndDvr {
    Set-S5Reg -Path 'HKCU:\Software\Microsoft\GameBar' -Name 'AllowAutoGameMode' -Value 1 -Backup
    Set-S5Reg -Path 'HKCU:\Software\Microsoft\GameBar' -Name 'AutoGameModeEnabled' -Value 1 -Backup
    Set-S5Reg -Path 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\GameDVR' -Name 'AppCaptureEnabled' -Value 0 -Backup
    Set-S5Reg -Path 'HKCU:\System\GameConfigStore' -Name 'GameDVR_Enabled' -Value 0 -Backup
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR' -Name 'AllowGameDVR' -Value 0 -Backup
}

function Invoke-S5MMCSSGaming {
    $base = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'
    Set-S5Reg -Path $base -Name 'SystemResponsiveness' -Value 0 -Backup
    Set-S5Reg -Path $base -Name 'NetworkThrottlingIndex' -Value 0xffffffff -Type DWord -Backup
    $games = Join-Path $base 'Tasks\Games'
    if (-not (Test-Path $games)) { New-Item -Path $games -Force | Out-Null }
    Set-S5Reg -Path $games -Name 'GPU Priority' -Value 8 -Backup
    Set-S5Reg -Path $games -Name 'Priority' -Value 6 -Backup
    Set-S5Reg -Path $games -Name 'Scheduling Category' -Value 'High' -Type String -Backup
    Set-S5Reg -Path $games -Name 'SFIO Priority' -Value 'High' -Type String -Backup
    Set-S5Reg -Path $games -Name 'Affinity' -Value 0 -Backup
}

function Invoke-S5NetworkLatency {
    $ifaces = Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object Status -eq 'Up'
    foreach ($iface in $ifaces) {
        Disable-NetAdapterLso -Name $iface.Name -ErrorAction SilentlyContinue
        Disable-NetAdapterRsc -Name $iface.Name -ErrorAction SilentlyContinue
    }
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters' -Name 'TcpAckFrequency' -Value 1 -Backup
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters' -Name 'TCPNoDelay' -Value 1 -Backup
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces' -Name 'TcpAckFrequency' -Value 1 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\MSMQ\Parameters' -Name 'TCPNoDelay' -Value 1 -Backup
    netsh int tcp set global autotuninglevel=disabled 2>$null | Out-Null
    netsh int tcp set global chimney=disabled 2>$null | Out-Null
    netsh int tcp set supplemental template=internet congestionprovider=ctcp 2>$null | Out-Null
    Write-S5Log 'Network latency pack applied (TcpNoDelay, adapter tuning)'
}

function Invoke-S5SvcHostSplit {
    param([double]$RamGb)
    $val = Get-S5SvcHostThreshold -RamGb $RamGb
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control' -Name 'SvcHostSplitThresholdInKB' -Value $val -Type DWord -Backup
    $gbEquiv = [math]::Round($val / 1024 / 1024, 0)
    Write-S5Log "SvcHostSplitThresholdInKB = $val (~${gbEquiv} GB threshold for ${RamGb} GB RAM) — groups services into fewer svchost.exe" 'OK'
    Write-S5Log 'REBOOT REQUIRED for process count drop' 'WARN'
}

function Invoke-S5WpbtDisable {
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager' -Name 'DisableWpbtExecution' -Value 1 -Backup
}

function Invoke-S5StorageSenseOff {
    Set-S5Reg -Path 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\StorageSense\Parameters\StoragePolicy' -Name '01' -Value 0 -Backup
}

function Invoke-S5HagsEnable {
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' -Name 'HwSchMode' -Value 2 -Backup
}

function Invoke-S5NvidiaHints {
  if ((Get-S5SystemProfile).GpuVendor -ne 'NVIDIA') { return }
  Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' -Name 'TdrDelay' -Value 10 -Backup
  Write-S5Log 'NVIDIA: TdrDelay set (reduces timeout crashes under load)'
  Write-S5Log 'TIP: Use NVIDIA Control Panel -> Manage 3D -> Shader Cache Size 10GB, Power=Prefer max performance' 'INFO'
}

function Invoke-S5DebloatAppx {
    $list = Get-Content (Join-Path $script:DataRoot 'debloat-appx.json') -Raw | ConvertFrom-Json
    foreach ($pkg in $list) {
        Get-AppxPackage -AllUsers "*$pkg*" -ErrorAction SilentlyContinue | Remove-AppxPackage -AllUsers -ErrorAction SilentlyContinue
        Get-AppxProvisionedPackage -Online | Where-Object DisplayName -like "*$pkg*" | Remove-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue
        Write-S5Log "Removed appx: $pkg"
    }
    $teams = "$env:LOCALAPPDATA\Microsoft\Teams\Update.exe"
    if (Test-Path $teams) {
        Start-Process $teams -ArgumentList '-uninstall' -Wait -ErrorAction SilentlyContinue
        Remove-Item (Split-Path $teams) -Recurse -Force -ErrorAction SilentlyContinue
    }
}

function Invoke-S5DisableServicesFromList {
    param([string[]]$Names, [switch]$SkipNetworkOnLaptop)
    $profile = Get-S5SystemProfile
    $skip = @(
        'iphlpsvc', 'Wcmsvc', 'LanmanWorkstation', 'NlaSvc', 'WlanSvc', 'EventLog', 'Dhcp', 'Dnscache',
        'SensrSvc', 'SensorService', 'SensorDataService', 'DisplayEnhancementService'
    )
    if ($profile.IsLaptop -and $SkipNetworkOnLaptop) { $skip += 'icssvc', 'iphlpsvc', 'LanmanWorkstation' }
    foreach ($svc in $Names) {
        if ($svc -in $skip) { continue }
        Disable-S5Service -Name $svc
    }
}

function Test-S5ProcessProtected {
    param([System.Diagnostics.Process]$Proc)
    $name = $Proc.ProcessName
    $keepPath = Join-Path $script:DataRoot 'apps-keep-list.json'
    if (Test-Path $keepPath) {
        $keep = Get-Content $keepPath -Raw | ConvertFrom-Json
        foreach ($k in @($keep.processNames)) {
            if ($name -like "$k*") { return $true }
        }
    }
    $wlPath = Join-Path $script:DataRoot 'process-whitelist.json'
    if (Test-Path $wlPath) {
        $wl = Get-Content $wlPath -Raw | ConvertFrom-Json
        if ($name -in @($wl.exactNames)) { return $true }
        foreach ($pfx in @($wl.prefixProtected)) {
            if ($name -like "$pfx*") { return $true }
        }
    }
    if ($Proc.Path -match '\\Windows\\(System32|SysWOW64|servicing)\\') { return $true }
    return $false
}

function Invoke-S5KillBloatProcesses {
    $listPath = Join-Path $script:DataRoot 'bloat-processes.json'
    $targets = if (Test-Path $listPath) {
        @(Get-Content $listPath -Raw | ConvertFrom-Json)
    } else {
        @('OneDrive', 'Teams', 'GameBar', 'SearchApp', 'WidgetService', 'Copilot', 'YourPhoneApp', 'PhoneExperienceHost')
    }
    foreach ($name in $targets) {
        if (Get-Command Test-S5KeepProcess -ErrorAction SilentlyContinue) {
            if (Test-S5KeepProcess -Name $name) { continue }
        }
        Get-Process -Name $name -ErrorAction SilentlyContinue | Where-Object {
            -not (Test-S5ProcessProtected $_)
        } | ForEach-Object {
            Write-S5Log "Stopping bloat process: $($_.ProcessName)"
            Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue
        }
    }
    Write-S5Log 'Bloat trim done — your keep list (Discord/Cursor/Brave/Snipping Tool) was not touched'
}

function Invoke-S5BackgroundTrim {
    param(
        [ValidateSet('Safe', 'Moderate')]
        [string]$Tier = 'Safe'
    )
    $before = Get-S5ProcessCount
    Write-S5Log "Background Trim ($Tier): process count before = $before"
    Invoke-S5KillBloatProcesses
    $safe = Get-Content (Join-Path $script:DataRoot 'services-safe.json') | ConvertFrom-Json
    Invoke-S5DisableServicesFromList -Names $safe -SkipNetworkOnLaptop
    if ($Tier -eq 'Moderate') {
        $sys = Get-S5SystemProfile
        if (-not $sys.IsLaptop) {
            $agg = Get-Content (Join-Path $script:DataRoot 'services-aggressive.json') | ConvertFrom-Json
            Invoke-S5DisableServicesFromList -Names $agg
        }
        $script:S5AppliedRebootTweaks.Add('background-trim-moderate') | Out-Null
    }
    $after = Get-S5ProcessCount
    $delta = $before - $after
    Write-S5Log "Background Trim complete: after = $after (change: $delta). Not a guarantee of any target count." 'OK'
    return [PSCustomObject]@{ Before = $before; After = $after; Delta = $delta }
}
function Invoke-S5DiskCleanup {
    $paths = @(
        "$env:TEMP\*",
        "$env:LOCALAPPDATA\Temp\*",
        "$env:WINDIR\Temp\*",
        "$env:LOCALAPPDATA\Microsoft\Windows\INetCache\*"
    )
    foreach ($p in $paths) {
        Remove-Item $p -Recurse -Force -ErrorAction SilentlyContinue
    }
    Clear-RecycleBin -Force -ErrorAction SilentlyContinue
    Write-S5Log 'Temp cleanup complete'
}

function Invoke-S5FanQuietPack {
    Set-S5LaptopQuietPower
    Disable-S5Service -Name 'SysMain'
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling' -Name 'PowerThrottlingOff' -Value 0 -Backup
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management' -Name 'DisablePagingExecutive' -Value 0 -Backup
    Write-S5Log 'Quiet thermal: Balanced power, SysMain off, reduced background CPU'
}

function Invoke-S5Profile {
    param(
        [ValidateSet('DesktopMaxFPS', 'LaptopPerformance', 'LaptopQuiet', 'CompetitiveNetwork', 'Custom')]
        [string]$Profile,
        [hashtable]$Options = @{}
    )

    $sys = Get-S5SystemProfile
    Write-S5Log "Applying profile: $Profile on $($sys.FormFactor) ($($sys.RamGb) GB RAM, $($sys.GpuVendor))"

    if ($Options.CreateRestorePoint -ne $false) { Invoke-S5RestorePoint | Out-Null }

    if ($Options.Telemetry -ne $false) { Invoke-S5TelemetryDisable }
    if ($Options.Visual -ne $false) { Invoke-S5VisualPerformance }
    if ($Options.Game -ne $false) { Invoke-S5GameModeAndDvr; Invoke-S5MMCSSGaming }
    if ($Options.SvcHost -ne $false) { Invoke-S5SvcHostSplit -RamGb $sys.RamGb }
    if ($Options.Wpbt -ne $false) { Invoke-S5WpbtDisable }
    if ($Options.Storage -ne $false) { Invoke-S5StorageSenseOff }
    if ($Options.Hags -ne $false) { Invoke-S5HagsEnable }

    if ($Options.Debloat -ne $false) { Invoke-S5DebloatAppx }
    if ($Options.KillBloat -ne $false) { Invoke-S5KillBloatProcesses }
    if ($Options.Cleanup -ne $false) { Invoke-S5DiskCleanup }

    $safe = Get-Content (Join-Path $script:DataRoot 'services-safe.json') | ConvertFrom-Json
    if ($Options.ServicesSafe -ne $false) {
        Invoke-S5DisableServicesFromList -Names $safe -SkipNetworkOnLaptop
    }

    if ($Options.ServicesAggressive -eq $true -and -not $sys.IsLaptop) {
        $agg = Get-Content (Join-Path $script:DataRoot 'services-aggressive.json') | ConvertFrom-Json
        Invoke-S5DisableServicesFromList -Names $agg
    } elseif ($Options.ServicesAggressive -eq $true -and $sys.IsLaptop) {
        $agg = Get-Content (Join-Path $script:DataRoot 'services-aggressive.json') | ConvertFrom-Json
        $laptopSkip = @('icssvc', 'iphlpsvc', 'LanmanWorkstation', 'WSearch')
        Invoke-S5DisableServicesFromList -Names ($agg | Where-Object { $_ -notin $laptopSkip })
    }

    switch ($Profile) {
        'DesktopMaxFPS' {
            Set-S5HighPerformanceDesktop
            if ($Options.Network -ne $false) { Invoke-S5NetworkLatency }
            Invoke-S5NvidiaHints
        }
        'LaptopPerformance' {
            Set-S5LaptopPerformancePower
            if ($Options.Network -ne $false) { Invoke-S5NetworkLatency }
            Invoke-S5NvidiaHints
        }
        'LaptopQuiet' {
            Invoke-S5FanQuietPack
        }
        'CompetitiveNetwork' {
            Invoke-S5NetworkLatency
            Invoke-S5MMCSSGaming
        }
    }

    Write-S5Log 'Profile complete. Reboot recommended for full effect.' 'OK'
}

function Invoke-S5TweakInterfaceTcp {
    $base = 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces'
    if (-not (Test-Path $base)) { return }
    Get-ChildItem $base -ErrorAction SilentlyContinue | ForEach-Object {
        Set-S5Reg -Path $_.PSPath -Name 'TcpAckFrequency' -Value 1 -Backup
        Set-S5Reg -Path $_.PSPath -Name 'TCPNoDelay' -Value 1 -Backup
    }
}

function Invoke-S5Tweak {
    param([Parameter(Mandatory)][string]$TweakId)

    switch ($TweakId) {
        'restore-point' { return Invoke-S5RestorePoint }
        'debloat-appx-standard' { Invoke-S5DebloatAppx; break }
        'debloat-kill-processes' { Invoke-S5KillBloatProcesses; break }
        'debloat-widgets-disable' {
            Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh' -Name 'AllowNewsAndInterests' -Value 0 -Backup
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' -Name 'TaskbarDa' -Value 0 -Backup
            break
        }
        'debloat-copilot-taskbar-off' {
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' -Name 'ShowCopilotButton' -Value 0 -Backup
            Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot' -Name 'TurnOffWindowsCopilot' -Value 1 -Backup
            break
        }
        'debloat-startup-suggestions-off' {
            Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent' -Name 'DisableWindowsConsumerFeatures' -Value 1 -Backup
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' -Name 'SubscribedContent-338389Enabled' -Value 0 -Backup
            break
        }
        'debloat-teams-uninstall' {
            $teams = "$env:LOCALAPPDATA\Microsoft\Teams\Update.exe"
            if (Test-Path $teams) {
                Start-Process $teams -ArgumentList '-uninstall' -Wait -ErrorAction SilentlyContinue
                Remove-Item (Split-Path $teams) -Recurse -Force -ErrorAction SilentlyContinue
                Write-S5Log 'Teams classic uninstall attempted'
            }
            break
        }
        'services-safe-tier' {
            $safe = Get-Content (Join-Path $script:DataRoot 'services-safe.json') | ConvertFrom-Json
            Invoke-S5DisableServicesFromList -Names $safe -SkipNetworkOnLaptop
            break
        }
        'services-aggressive-tier' {
            $agg = Get-Content (Join-Path $script:DataRoot 'services-aggressive.json') | ConvertFrom-Json
            $sys = Get-S5SystemProfile
            if ($sys.IsLaptop) {
                $skip = @('icssvc', 'iphlpsvc', 'LanmanWorkstation', 'WSearch')
                Invoke-S5DisableServicesFromList -Names ($agg | Where-Object { $_ -notin $skip })
            } else {
                Invoke-S5DisableServicesFromList -Names $agg
            }
            break
        }
        'service-sysmain-disable' { Disable-S5Service -Name 'SysMain'; break }
        'game-mode-enable' {
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\GameBar' -Name 'AllowAutoGameMode' -Value 1 -Backup
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\GameBar' -Name 'AutoGameModeEnabled' -Value 1 -Backup
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\GameBar' -Name 'GameModeEnabled' -Value 1 -Backup
            break
        }
        'game-dvr-disable' {
            Set-S5Reg -Path 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\GameDVR' -Name 'AppCaptureEnabled' -Value 0 -Backup
            Set-S5Reg -Path 'HKCU:\System\GameConfigStore' -Name 'GameDVR_Enabled' -Value 0 -Backup
            Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR' -Name 'AllowGameDVR' -Value 0 -Backup
            break
        }
        'game-bar-disable' {
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\GameBar' -Name 'UseNexusForGameBarEnabled' -Value 0 -Backup
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\GameBar' -Name 'ShowStartupPanel' -Value 0 -Backup
            Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR' -Name 'AllowGameDVR' -Value 0 -Backup
            break
        }
        'hags-enable' { Invoke-S5HagsEnable; break }
        'fullscreen-optimizations-disable' {
            Set-S5Reg -Path 'HKCU:\System\GameConfigStore' -Name 'GameDVR_FSEBehaviorMode' -Value 2 -Backup
            Set-S5Reg -Path 'HKCU:\System\GameConfigStore' -Name 'GameDVR_HonorUserFSEBehaviorMode' -Value 1 -Backup
            Set-S5Reg -Path 'HKCU:\System\GameConfigStore' -Name 'GameDVR_DXGIHonorFSEWindowsCompatible' -Value 1 -Backup
            Set-S5Reg -Path 'HKCU:\System\GameConfigStore' -Name 'GameDVR_EFSEFeatureFlags' -Value 0 -Backup
            break
        }
        'windowed-games-optimization' {
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences' -Name 'DirectXUserGlobalSettings' -Value 'SwapEffectUpgradeEnable=1;' -Type String -Backup
            Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' -Name 'HwSchMode' -Value 2 -Backup
            break
        }
        'mmcss-system-responsiveness' {
            Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' -Name 'SystemResponsiveness' -Value 10 -Backup
            break
        }
        'mmcss-network-throttle-off' {
            Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' -Name 'NetworkThrottlingIndex' -Value 0xffffffff -Backup
            break
        }
        'mmcss-games-scheduling-high' {
            $games = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games'
            if (-not (Test-Path $games)) { New-Item -Path $games -Force | Out-Null }
            Set-S5Reg -Path $games -Name 'Scheduling Category' -Value 'High' -Type String -Backup
            Set-S5Reg -Path $games -Name 'SFIO Priority' -Value 'High' -Type String -Backup
            break
        }
        'mmcss-games-gpu-priority' {
            $games = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games'
            if (-not (Test-Path $games)) { New-Item -Path $games -Force | Out-Null }
            Set-S5Reg -Path $games -Name 'GPU Priority' -Value 8 -Backup
            Set-S5Reg -Path $games -Name 'Priority' -Value 6 -Backup
            break
        }
        'win32-priority-separation' {
            Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl' -Name 'Win32PrioritySeparation' -Value 38 -Backup
            break
        }
        'vbs-disable' {
            Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard' -Name 'EnableVirtualizationBasedSecurity' -Value 0 -Backup
            Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard' -Name 'RequirePlatformSecurityFeatures' -Value 0 -Backup
            Write-S5Log 'VBS disabled—reboot required. Re-enable in Windows Security if needed.' 'WARN'
            break
        }
        'memory-integrity-disable' {
            Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity' -Name 'Enabled' -Value 0 -Backup
            Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\CredentialGuard' -Name 'Enabled' -Value 0 -Backup
            Write-S5Log 'Memory Integrity policy off—confirm in Core Isolation UI after reboot.' 'WARN'
            break
        }
        'wpbt-disable' { Invoke-S5WpbtDisable; break }
        'storage-sense-off' { Invoke-S5StorageSenseOff; break }
        'visual-performance-pack' { Invoke-S5VisualPerformance; break }
        'disable-pointer-precision' {
            Set-S5Reg -Path 'HKCU:\Control Panel\Mouse' -Name 'MouseSpeed' -Value '0' -Type String -Backup
            Set-S5Reg -Path 'HKCU:\Control Panel\Mouse' -Name 'MouseThreshold1' -Value '0' -Type String -Backup
            Set-S5Reg -Path 'HKCU:\Control Panel\Mouse' -Name 'MouseThreshold2' -Value '0' -Type String -Backup
            break
        }
        'network-tcp-nodelay' {
            Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters' -Name 'TCPNoDelay' -Value 1 -Backup
            break
        }
        'network-tcp-ack-frequency' {
            Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters' -Name 'TcpAckFrequency' -Value 1 -Backup
            break
        }
        'network-interface-tcp-tweak' { Invoke-S5TweakInterfaceTcp; break }
        'network-disable-lso-rsc' {
            $ifaces = Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object Status -eq 'Up'
            foreach ($iface in $ifaces) {
                Disable-NetAdapterLso -Name $iface.Name -ErrorAction SilentlyContinue
                Disable-NetAdapterRsc -Name $iface.Name -ErrorAction SilentlyContinue
            }
            break
        }
        'network-autotuning-disabled' {
            netsh int tcp set global autotuninglevel=disabled 2>$null | Out-Null
            netsh int tcp set global chimney=disabled 2>$null | Out-Null
            Write-S5Log 'TCP autotuning/chimney disabled via netsh'
            break
        }
        'network-qos-disable' {
            Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Psched' -Name 'NonBestEffortLimit' -Value 0 -Backup
            break
        }
        'network-dns-cache-optimize' {
            Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\Dnscache\Parameters' -Name 'MaxCacheTtl' -Value 86400 -Backup
            Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\Dnscache\Parameters' -Name 'MaxNegativeCacheTtl' -Value 5 -Backup
            break
        }
        'network-disable-teredo' {
            netsh interface teredo set state disabled 2>$null | Out-Null
            Write-S5Log 'Teredo disabled via netsh'
            break
        }
        'network-disable-nagle-interfaces' { Invoke-S5NetworkLatency; break }
        'power-ultimate-desktop' { Set-S5HighPerformanceDesktop; break }
        'power-high-laptop' { Set-S5LaptopPerformancePower; break }
        'power-balanced-quiet' { Set-S5LaptopQuietPower; break }
        'power-throttling-off' {
            Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling' -Name 'PowerThrottlingOff' -Value 1 -Backup
            break
        }
        'power-usb-selective-suspend-off' {
            powercfg -setacvalueindex SCHEME_CURRENT 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 0 2>$null | Out-Null
            powercfg -setdcvalueindex SCHEME_CURRENT 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 0 2>$null | Out-Null
            powercfg -setactive SCHEME_CURRENT 2>$null | Out-Null
            Write-S5Log 'USB selective suspend disabled'
            break
        }
        'power-pci-aspm-off' {
            powercfg -setacvalueindex SCHEME_CURRENT 501a4d13-42af-4429-9fd1-a821819413e1 ee12f906-d277-404b-b6da-e5fa1a576df5 0 2>$null | Out-Null
            powercfg -setactive SCHEME_CURRENT 2>$null | Out-Null
            Write-S5Log 'PCIe ASPM disabled on active scheme'
            break
        }
        'thermal-quiet-fan-pack' { Invoke-S5FanQuietPack; break }
        'telemetry-allow-off' {
            Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection' -Name 'AllowTelemetry' -Value 0 -Backup
            Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection' -Name 'AllowTelemetry' -Value 0 -Backup
            break
        }
        'telemetry-diagtrack-disable' { Disable-S5Service -Name 'DiagTrack'; Disable-S5Service -Name 'dmwappushservice'; break }
        'privacy-advertising-id-off' {
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo' -Name 'Enabled' -Value 0 -Backup
            break
        }
        'privacy-cortana-off' {
            Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search' -Name 'AllowCortana' -Value 0 -Backup
            break
        }
        'privacy-activity-history-off' {
            Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' -Name 'PublishUserActivities' -Value 0 -Backup
            Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' -Name 'UploadUserActivities' -Value 0 -Backup
            break
        }
        'privacy-location-off' {
            Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\LocationAndSensors' -Name 'DisableLocation' -Value 1 -Backup
            Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\LocationAndSensors' -Name 'DisableLocationScripting' -Value 1 -Backup
            break
        }
        'privacy-feedback-off' {
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\Siuf\Rules' -Name 'NumberOfSIUFInPeriod' -Value 0 -Backup
            Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection' -Name 'DoNotShowFeedbackNotifications' -Value 1 -Backup
            break
        }
        'privacy-tailored-experiences-off' {
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy' -Name 'TailoredExperiencesWithDiagnosticDataEnabled' -Value 0 -Backup
            break
        }
        'gpu-nvidia-tdr-delay' { Invoke-S5NvidiaHints; break }
        'gpu-disable-mpo' {
            Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows\Dwm' -Name 'OverlayTestMode' -Value 5 -Backup
            Write-S5Log 'MPO disabled—reboot and test multi-monitor stutter' 'WARN'
            break
        }
        'gpu-amd-log-hints' {
            if ((Get-S5SystemProfile).GpuVendor -eq 'AMD') {
                Write-S5Log 'AMD: Radeon Software -> Gaming -> Anti-Lag On, Chill Off, Texture Filtering Performance' 'INFO'
            } else { Write-S5Log 'Skipped AMD hints (no AMD GPU detected)' 'INFO' }
            break
        }
        'gpu-intel-log-hints' {
            if ((Get-S5SystemProfile).GpuVendor -eq 'Intel') {
                Write-S5Log 'Intel: Arc Control -> Power -> Max Performance; disable VSync globally if competitive' 'INFO'
            } else { Write-S5Log 'Skipped Intel hints (no Intel dGPU detected)' 'INFO' }
            break
        }
        'gpu-nvidia-log-hints' {
            if ((Get-S5SystemProfile).GpuVendor -eq 'NVIDIA') {
                Write-S5Log 'NVIDIA: Control Panel -> Shader Cache 10GB, Low Latency On, Power Prefer Max Performance' 'INFO'
            } else { Write-S5Log 'Skipped NVIDIA hints (no NVIDIA GPU detected)' 'INFO' }
            break
        }
        'cleanup-temp-files' { Invoke-S5DiskCleanup; break }
        'cleanup-recycle-bin' { Clear-RecycleBin -Force -ErrorAction SilentlyContinue; Write-S5Log 'Recycle bin emptied'; break }
        'cleanup-delivery-optimization' {
            Remove-Item "$env:SystemRoot\ServiceProfiles\NetworkService\AppData\Local\Microsoft\Windows\DeliveryOptimization\Cache\*" -Recurse -Force -ErrorAction SilentlyContinue
            Write-S5Log 'Delivery Optimization cache cleared'
            break
        }
        'svchost-split-ram' { Invoke-S5SvcHostSplit -RamGb (Get-S5SystemProfile).RamGb; break }
        'disable-background-apps' {
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications' -Name 'GlobalUserDisabled' -Value 1 -Backup
            Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy' -Name 'LetAppsRunInBackground' -Value 2 -Backup
            break
        }
        'disable-suggestions-settings' {
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' -Name 'SubscribedContent-310093Enabled' -Value 0 -Backup
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' -Name 'SubscribedContent-338393Enabled' -Value 0 -Backup
            break
        }
        'explorer-show-extensions' {
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' -Name 'HideFileExt' -Value 0 -Backup
            break
        }
        'advanced-edge-remove' {
            winget uninstall 'Microsoft.Edge' --accept-source-agreements 2>$null | Out-Null
            Write-S5Log 'Edge removal attempted via winget—may fail on some builds' 'WARN'
            break
        }
        'advanced-onedrive-remove' {
            $od = "$env:SystemRoot\SysWOW64\OneDriveSetup.exe"
            if (-not (Test-Path $od)) { $od = "$env:SystemRoot\System32\OneDriveSetup.exe" }
            if (Test-Path $od) { Start-Process $od -ArgumentList '/uninstall' -Wait -ErrorAction SilentlyContinue }
            Write-S5Log 'OneDrive uninstall attempted' 'WARN'
            break
        }
        'advanced-disable-hibernation' { powercfg /hibernate off 2>$null | Out-Null; Write-S5Log 'Hibernation disabled'; break }
        'advanced-disable-fast-startup' {
            Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' -Name 'HiberbootEnabled' -Value 0 -Backup
            break
        }
        'advanced-disable-search-indexing' { Disable-S5Service -Name 'WSearch'; break }
        'advanced-disable-xbox-services' {
            foreach ($s in @('XblAuthManager', 'XblGameSave', 'XboxNetApiSvc', 'XboxGipSvc')) { Disable-S5Service -Name $s }
            break
        }
        'gaming-disable-gamebar-presence' {
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\BackgroundAccessApplications' -Name 'Microsoft.XboxGameCallableUI_cw5n1h2txyewy' -Value 0 -Backup -ErrorAction SilentlyContinue
            break
        }
        'power-display-never-dim-ac' {
            powercfg -change -monitor-timeout-ac 0 2>$null | Out-Null
            powercfg -change -standby-timeout-ac 0 2>$null | Out-Null
            break
        }
        'streamer-disable-notifications' {
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings' -Name 'NOC_GLOBAL_SETTING_TOASTS_ENABLED' -Value 0 -Backup
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\PushNotifications' -Name 'ToastEnabled' -Value 0 -Backup
            break
        }
        'background-trim-safe' {
            $r = Invoke-S5BackgroundTrim -Tier Safe
            if ($script:S5UiProcessCallback) { & $script:S5UiProcessCallback $r.Before $r.After }
            break
        }
        'background-trim-moderate' {
            $r = Invoke-S5BackgroundTrim -Tier Moderate
            if ($script:S5UiProcessCallback) { & $script:S5UiProcessCallback $r.Before $r.After }
            break
        }
        'delivery-optimization-upload-off' {
            Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\DeliveryOptimization\Config' -Name 'DODownloadMode' -Value 0 -Backup
            Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization' -Name 'DODownloadMode' -Value 0 -Backup
            Write-S5Log 'Delivery Optimization set to LAN-only / off upload'
            break
        }
        'mmcss-system-responsiveness-zero' {
            Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' -Name 'SystemResponsiveness' -Value 0 -Backup
            Write-S5Log 'MMCSS SystemResponsiveness=0 (reboot recommended)' 'WARN'
            break
        }
        'game-roblox-priority-hint' {
            Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games' -Name 'Priority' -Value 6 -Backup -ErrorAction SilentlyContinue
            Write-S5Log 'Roblox: use borderless fullscreen; close browser overlays; Game Mode on' 'INFO'
            break
        }
        'game-fivem-network-pack' {
            Invoke-S5NetworkLatency
            Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl' -Name 'Win32PrioritySeparation' -Value 38 -Backup
            Write-S5Log 'FiveM: prefer Ethernet; disable VPN overlays; close Chrome while playing' 'INFO'
            break
        }
        'game-cod-network-pack' {
            Invoke-S5NetworkLatency
            Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' -Name 'NetworkThrottlingIndex' -Value 0xffffffff -Backup
            Write-S5Log 'CoD: disable Game DVR; use fullscreen exclusive where stable' 'INFO'
            break
        }
        'game-cs2-low-latency-pack' {
            Invoke-S5NetworkLatency
            Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl' -Name 'Win32PrioritySeparation' -Value 38 -Backup
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' -Name 'AppCaptureEnabled' -Value 0 -Backup
            Write-S5Log 'CS2: -high launch option; disable Reflex only if you see stutter; use Ethernet' 'INFO'
            break
        }
        'disable-transparency' {
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' -Name 'EnableTransparency' -Value 0 -Backup
            break
        }
        'disable-spotlight' {
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' -Name 'RotatingLockScreenEnabled' -Value 0 -Backup
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' -Name 'SubscribedContent-338387Enabled' -Value 0 -Backup
            break
        }
        'disable-windows-tips' {
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' -Name 'SoftLandingEnabled' -Value 0 -Backup
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' -Name 'SubscribedContent-310093Enabled' -Value 0 -Backup
            break
        }
        'disable-cloud-clipboard' {
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\Clipboard' -Name 'EnableClipboardHistory' -Value 0 -Backup
            break
        }
        'disable-wifi-sense' {
            Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\WcmSvc\wifinetworkmanager\config' -Name 'AutoConnectAllowedOEM' -Value 0 -Backup -ErrorAction SilentlyContinue
            break
        }
        'disable-remote-assistance' {
            Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Remote Assistance' -Name 'fAllowToGetHelp' -Value 0 -Backup
            break
        }
        'disable-print-spooler' { Disable-S5Service -Name 'Spooler'; break }
        'processor-performance-boost' {
            powercfg -setacvalueindex SCHEME_CURRENT 54533251-82be-4824-96c1-47b60b740d00 be337238-0d82-4146-a960-4f3749a470a6 2 2>$null | Out-Null
            powercfg -setactive SCHEME_CURRENT 2>$null | Out-Null
            Write-S5Log 'Processor performance boost mode: aggressive (AC)'
            break
        }
        'disable-dynamic-ticking' {
            bcdedit /set disabledynamictick yes 2>&1 | ForEach-Object { Write-S5Log $_ }
            Write-S5Log 'Dynamic tick disabled — reboot required' 'WARN'
            break
        }
        'disable-auto-hdr' {
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences' -Name 'DirectXUserGlobalSettings' -Value 'SwapEffectUpgradeEnable=1;AutoHDR=0;' -Type String -Backup
            break
        }
        'network-multimedia-throttle-moderate' {
            Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' -Name 'NetworkThrottlingIndex' -Value 20 -Backup
            Write-S5Log 'NetworkThrottlingIndex=20 (conservative vs full disable)'
            break
        }
        'privacy-game-tracking-off' {
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' -Name 'GamePanelEnabled' -Value 0 -Backup
            break
        }
        'disable-lock-screen-spotlight' {
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Lock Screen' -Name 'LockScreenOverlayEnabled' -Value 0 -Backup -ErrorAction SilentlyContinue
            break
        }
        'visual-disable-transparency' {
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' -Name 'EnableTransparency' -Value 0 -Backup
            break
        }
        'visual-disable-animations' {
            Set-S5Reg -Path 'HKCU:\Control Panel\Desktop\WindowMetrics' -Name 'MinAnimate' -Value '0' -Type String -Backup
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' -Name 'TaskbarAnimations' -Value 0 -Backup
            break
        }
        'startup-disable-delay' {
            Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System' -Name 'DelayedDesktopSwitch' -Value 0 -Backup -ErrorAction SilentlyContinue
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Serialize' -Name 'StartupDelayInMSec' -Value 0 -Backup -ErrorAction SilentlyContinue
            Write-S5Log 'Startup delays reduced'
            break
        }
        'game-roblox-cpu-priority' {
            Invoke-S5Tweak -TweakId 'game-roblox-priority-hint' | Out-Null
            return $true
        }
        'game-cod-competitive-pack' {
            Invoke-S5Tweak -TweakId 'game-cod-network-pack' | Out-Null
            return $true
        }
        'game-cs2-mmcss-pack' {
            Invoke-S5Tweak -TweakId 'game-cs2-low-latency-pack' | Out-Null
            return $true
        }
        'service-print-spooler-disable' { Disable-S5Service -Name 'Spooler'; break }
        'service-remote-registry-disable' { Disable-S5Service -Name 'RemoteRegistry'; break }
        'network-disable-ipv6-tunneling' {
            netsh interface teredo set state disabled 2>$null | Out-Null
            netsh interface 6to4 set state disabled 2>$null | Out-Null
            Write-S5Log 'IPv6 tunnel adapters disabled via netsh'
            break
        }
        'privacy-disable-app-launch-tracking' {
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' -Name 'Start_TrackProgs' -Value 0 -Backup
            break
        }
        'debloat-disable-onedrive-run' {
            Remove-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name 'OneDrive' -ErrorAction SilentlyContinue
            Write-S5Log 'OneDrive Run key removed'
            break
        }
        'idle-process-optimizer' {
            Invoke-S5KillBloatProcesses
            $safe = Get-Content (Join-Path $script:DataRoot 'services-safe.json') | ConvertFrom-Json
            Invoke-S5DisableServicesFromList -Names $safe -SkipNetworkOnLaptop
            Disable-S5Service -Name 'SysMain'
            Invoke-S5Tweak -TweakId 'debloat-startup-suggestions-off' | Out-Null
            Invoke-S5Tweak -TweakId 'memory-standby-clear' | Out-Null
            Invoke-S5Tweak -TweakId 'disable-widgets-feed' | Out-Null
            Write-S5Log 'Idle process optimizer stack complete'
            break
        }
        'memory-standby-clear' {
            . (Join-Path $script:Root 'Modules\MemoryStandby-S5.ps1')
            Invoke-S5MemoryStandbyPurge -Mode normal | Out-Null
            break
        }
        'disable-transparency-effects' {
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' -Name 'EnableTransparency' -Value 0 -Backup
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\DWM' -Name 'ColorPrevalence' -Value 0 -Backup
            break
        }
        'focus-assist-always-off' {
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\CloudStore\Store\Cache\DefaultAccount\$windows.data.notifications.quiethourssettings\Current' -Name 'Data' -Value 0 -ErrorAction SilentlyContinue
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings' -Name 'NOC_GLOBAL_SETTING_TOASTS_ENABLED' -Value 0 -Backup -ErrorAction SilentlyContinue
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications' -Name 'GlobalUserDisabled' -Value 1 -Backup -ErrorAction SilentlyContinue
            break
        }
        'notifications-toast-off' {
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\PushNotifications' -Name 'ToastEnabled' -Value 0 -Backup
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' -Name 'SubscribedContent-310093Enabled' -Value 0 -Backup
            break
        }
        'process-priority-separation-on' {
            Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl' -Name 'Win32PrioritySeparation' -Value 38 -Backup
            break
        }
        'power-throttling-off' {
            Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling' -Name 'PowerThrottlingOff' -Value 1 -Backup
            break
        }
        'disable-background-store-updates' {
            Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\WindowsStore' -Name 'AutoDownload' -Value 2 -Backup
            break
        }
        'game-roblox-low-end-pack' {
            foreach ($id in @('game-mode-enable','game-dvr-disable','visual-performance-pack','network-tcp-nodelay','game-roblox-priority-hint')) {
                Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
            }
            break
        }
        'game-fivem-max-pack' {
            Invoke-S5Tweak -TweakId 'game-fivem-gta-max-pack' -ErrorAction SilentlyContinue | Out-Null
            break
        }
        'game-cod-max-pack' {
            foreach ($id in @('game-cod-network-pack','mmcss-games-scheduling-high','game-dvr-disable','delivery-optimization-upload-off')) {
                Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
            }
            break
        }
        'game-cs2-max-pack' {
            foreach ($id in @('game-cs2-low-latency-pack','process-priority-separation-on','disable-transparency-effects')) {
                Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
            }
            break
        }
        'nvidia-shader-cache-hint' {
            Write-S5Log 'NVIDIA: Control Panel → Manage 3D → Shader Cache Size 10GB, Low Latency Mode On, Power management Prefer max performance' 'INFO'
            Invoke-S5NvidiaHints
            break
        }
        'amd-radeon-performance-hint' {
            Write-S5Log 'AMD: Radeon Software → Gaming → Anti-Lag On, Radeon Chill Off, Texture Filtering Performance' 'INFO'
            break
        }
        'intel-arc-hint' {
            Write-S5Log 'Intel Arc: Arc Control → Performance → GPU performance mode, enable HAGS in Windows if stable' 'INFO'
            break
        }
        'disable-widgets-feed' {
            Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh' -Name 'AllowNewsAndInterests' -Value 0 -Backup
            Invoke-S5Tweak -TweakId 'debloat-widgets-disable' | Out-Null
            break
        }
        'disable-xbox-gamebar-presence' {
            Invoke-S5Tweak -TweakId 'game-bar-disable' | Out-Null
            Invoke-S5Tweak -TweakId 'game-dvr-disable' | Out-Null
            break
        }
        'service-wer-disable' { Disable-S5Service -Name 'WerSvc'; break }
        'service-dmwappush-disable' { Disable-S5Service -Name 'dmwappushservice'; break }
        'network-dns-prefetch-off' {
            Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Psched' -Name 'NonBestEffortLimit' -Value 0 -Backup -ErrorAction SilentlyContinue
            Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' -Name 'NetworkThrottlingIndex' -Value 0xffffffff -Backup
            break
        }
        'win11-widgets-off' { Invoke-S5Tweak -TweakId 'disable-widgets-feed' | Out-Null; break }
        'win11-copilot-policy-off' { Invoke-S5Tweak -TweakId 'debloat-copilot-taskbar-off' | Out-Null; break }
        'telemetry-disable-pack' { Invoke-S5TelemetryDisable; break }
        'game-fortnite-max-pack' {
            foreach ($id in @(
                'game-mode-enable','game-dvr-disable','game-bar-disable','fullscreen-optimizations-disable',
                'mmcss-games-scheduling-high','mmcss-network-throttle-off','network-tcp-nodelay',
                'network-disable-nagle-interfaces','background-trim-safe','disable-transparency-effects',
                'win32-priority-separation','disable-pointer-precision','power-throttling-off'
            )) { Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null }
            Write-S5Log 'Fortnite pack: use Performance mode in-game, DX12, disable replays' 'INFO'
            break
        }
        'game-valorant-pack' {
            foreach ($id in @('game-cs2-low-latency-pack','disable-pointer-precision','game-dvr-disable','focus-assist-always-off')) {
                Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
            }
            break
        }
        'game-apex-pack' {
            foreach ($id in @('game-mode-enable','visual-performance-pack','background-trim-safe','network-tcp-nodelay')) {
                Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
            }
            break
        }
        'disable-memory-compression' {
            Disable-MMAgent -mc -ErrorAction SilentlyContinue
            Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management' -Name 'DisableCompression' -Value 1 -Backup
            Write-S5Log 'Memory compression disabled — reboot recommended'
            break
        }
        'timer-resolution-request' {
            $sig = @'
[DllImport("winmm.dll")]
public static extern uint timeBeginPeriod(uint uPeriod);
'@
            Add-Type -MemberDefinition $sig -Name 'S5Winmm' -Namespace 'S5' -ErrorAction SilentlyContinue
            [S5.S5Winmm]::timeBeginPeriod(1) | Out-Null
            Write-S5Log 'Requested 1ms timer resolution (session)'
            break
        }
        'nvidia-low-latency-hint' {
            Write-S5Log 'NVIDIA: Low Latency Mode On + in-game Reflex On + cap FPS ~ refresh+3' 'INFO'
            Invoke-S5NvidiaHints
            break
        }
        'msi-mode-gpu-hint' {
            Write-S5Log 'MSI mode: Download MSI Utility v3 from MSI official site → enable MSI for GPU → reboot' 'INFO'
            break
        }
        'disable-core-isolation-ui' {
            Start-Process 'windowsdefender://coreisolation'
            Write-S5Log 'Opened Core isolation — only disable Memory integrity if you accept security tradeoff' 'WARN'
            break
        }
        'usb-selective-suspend-off' {
            powercfg -setacvalueindex SCHEME_CURRENT 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 0 2>$null | Out-Null
            powercfg -setactive SCHEME_CURRENT 2>$null | Out-Null
            Write-S5Log 'USB selective suspend disabled (AC)'
            break
        }
        'pci-express-link-power-off' {
            powercfg -setacvalueindex SCHEME_CURRENT 501a4d13-42af-4429-9fd1-a821b338b8df ee12f906-d277-404b-b6da-e5fa1a576df5 0 2>$null | Out-Null
            powercfg -setactive SCHEME_CURRENT 2>$null | Out-Null
            Write-S5Log 'PCIe link state power management off (AC)'
            break
        }
        'disable-hpet-policy' {
            bcdedit /deletevalue useplatformclock 2>$null | Out-Null
            Write-S5Log 'HPET: useplatformclock removed — reboot. Revert: bcdedit /set useplatformclock true' 'WARN'
            break
        }
        'startup-delay-zero' {
            Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Serialize' -Name 'StartupDelayInMSec' -Value 0 -Backup
            break
        }
        'hidden-tweak-menu-show-delay' {
            Set-S5Reg -Path 'HKCU:\Control Panel\Desktop' -Name 'MenuShowDelay' -Value '0' -Type String -Backup
            break
        }
        'hidden-tweak-wait-to-kill' {
            Set-S5Reg -Path 'HKCU:\Control Panel\Desktop' -Name 'WaitToKillAppTimeout' -Value '2000' -Type String -Backup
            Set-S5Reg -Path 'HKCU:\Control Panel\Desktop' -Name 'HungAppTimeout' -Value '2000' -Type String -Backup
            break
        }
        'process-hunter-ultra-safe' {
            Invoke-S5Tweak -TweakId 'idle-process-optimizer' | Out-Null
            Invoke-S5Tweak -TweakId 'debloat-kill-processes' | Out-Null
            Invoke-S5Tweak -TweakId 'memory-standby-clear' | Out-Null
            Invoke-S5Tweak -TweakId 'svchost-split-ram' | Out-Null
            Invoke-S5Tweak -TweakId 'scheduled-tasks-bloat-disable' | Out-Null
            break
        }
        'scheduled-tasks-bloat-disable' {
            . (Join-Path $script:Root 'Modules\ScheduledTasks-S5.ps1')
            Invoke-S5DisableBloatScheduledTasks | Out-Null
            break
        }
        'steam-no-webhelper' {
            . (Join-Path $script:Root 'Modules\Steam-S5.ps1')
            Install-S5NoSteamWebHelper | Out-Null
            break
        }
        'steam-remove-webhelper' {
            . (Join-Path $script:Root 'Modules\Steam-S5.ps1')
            Remove-S5NoSteamWebHelper
            break
        }
        'cpu-gaming-priority-pack' {
            Invoke-S5MMCSSGaming
            Invoke-S5Tweak -TweakId 'process-priority-separation-on' | Out-Null
            Invoke-S5Tweak -TweakId 'mmcss-system-responsiveness-zero' -ErrorAction SilentlyContinue | Out-Null
            break
        }
        'gpu-nvidia-full-hint-pack' {
            Invoke-S5Tweak -TweakId 'nvidia-low-latency-hint' | Out-Null
            Invoke-S5Tweak -TweakId 'hags-enable' | Out-Null
            Invoke-S5Tweak -TweakId 'windowed-games-optimization' -ErrorAction SilentlyContinue | Out-Null
            break
        }
        'gpu-amd-full-hint-pack' {
            Invoke-S5Tweak -TweakId 'amd-radeon-performance-hint' | Out-Null
            Invoke-S5Tweak -TweakId 'hags-enable' | Out-Null
            break
        }
        'network-gaming-full-pack' {
            Invoke-S5NetworkLatency
            Invoke-S5Tweak -TweakId 'network-dns-prefetch-off' | Out-Null
            Invoke-S5Tweak -TweakId 'delivery-optimization-upload-off' -ErrorAction SilentlyContinue | Out-Null
            break
        }
        'registry-gaming-tweaks-pack' {
            Invoke-S5VisualPerformance
            Invoke-S5GameModeAndDvr
            Invoke-S5Tweak -TweakId 'fullscreen-optimizations-disable' | Out-Null
            Invoke-S5Tweak -TweakId 'hidden-tweak-menu-show-delay' | Out-Null
            break
        }
        'fortnite-pro-pack' {
            Invoke-S5Tweak -TweakId 'game-fortnite-max-pack' | Out-Null
            Invoke-S5Tweak -TweakId 'steam-no-webhelper' -ErrorAction SilentlyContinue | Out-Null
            Invoke-S5Tweak -TweakId 'cpu-gaming-priority-pack' -ErrorAction SilentlyContinue | Out-Null
            break
        }
        'device-max-safe-pack' {
            $p = Get-S5SystemProfile
            Invoke-S5Tweak -TweakId 'restore-point' | Out-Null
            Invoke-S5Tweak -TweakId 'process-hunter-ultra-safe' | Out-Null
            Invoke-S5Tweak -TweakId 'svchost-split-ram' | Out-Null
            Invoke-S5Tweak -TweakId 'registry-gaming-tweaks-pack' | Out-Null
            Invoke-S5Tweak -TweakId 'network-gaming-full-pack' | Out-Null
            if ($p.GpuVendor -match 'NVIDIA') { Invoke-S5Tweak -TweakId 'gpu-nvidia-full-hint-pack' | Out-Null }
            elseif ($p.GpuVendor -match 'AMD') { Invoke-S5Tweak -TweakId 'gpu-amd-full-hint-pack' | Out-Null }
            break
        }
        'disable-xbox-background' {
            foreach ($s in @('XblAuthManager','XblGameSave','XboxGipSvc','XboxNetApiSvc')) { Disable-S5Service -Name $s }
            break
        }
        'disable-print-spooler-if-unused' { Disable-S5Service -Name 'Spooler'; break }
        'disable-windows-search-index' { Disable-S5Service -Name 'WSearch'; break }
        'gpu-preferred-max-performance' {
            Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling' -Name 'PowerThrottlingOff' -Value 1 -Backup
            break
        }
        'disable-game-dvr-full' { Invoke-S5GameModeAndDvr; Invoke-S5Tweak -TweakId 'game-dvr-disable' | Out-Null; break }
        'network-dns-cloudflare' {
            Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object Status -eq 'Up' | ForEach-Object {
                Set-DnsClientServerAddress -InterfaceIndex $_.ifIndex -ServerAddresses ('1.1.1.1','1.0.0.1') -ErrorAction SilentlyContinue
            }
            Write-S5Log 'DNS set to Cloudflare 1.1.1.1 / 1.0.0.1 on active adapters'
            break
        }
        'tool-core-parking-off' {
            . (Join-Path $script:Root 'Modules\Performance-S5.ps1')
            Invoke-S5CoreParkingDisable
            break
        }
        'tool-memreduct-full' {
            . (Join-Path $script:Root 'Modules\Performance-S5.ps1')
            Invoke-S5MemReductFull
            break
        }
        'tool-network-exitlag-style' {
            . (Join-Path $script:Root 'Modules\Performance-S5.ps1')
            Invoke-S5NetworkExitLagStyle
            break
        }
        'gta-settings-auto-apply' {
            . (Join-Path $script:Root 'Modules\GtaFiveM-S5.ps1')
            Invoke-S5GtaSettingsAutoApply | Out-Null
            break
        }
        'gta-settings-safe-apply' {
            . (Join-Path $script:Root 'Modules\FivemUltimate-S5.ps1')
            Invoke-S5GtaSettingsSafeApply | Out-Null
            break
        }
        'fivem-display-safe-pack' {
            . (Join-Path $script:Root 'Modules\FivemUltimate-S5.ps1')
            Invoke-S5FivemDisplaySafe
            break
        }
        'fivem-display-repair-pack' {
            . (Join-Path $script:Root 'Modules\FivemUltimate-S5.ps1')
            Invoke-S5RepairFivemDisplay
            break
        }
        '5s-fivem-ultimate-safe-pack' {
            . (Join-Path $script:Root 'Modules\FivemUltimate-S5.ps1')
            Invoke-S5FivemUltimate
            break
        }
        'game-fivem-gta-max-pack' {
            . (Join-Path $script:Root 'Modules\FivemUltimate-S5.ps1')
            Invoke-S5FivemDisplaySafe
            Invoke-S5GtaSettingsSafeApply | Out-Null
            foreach ($id in @(
                'restore-point','tool-core-parking-off','tool-network-exitlag-style','game-mode-enable',
                'game-dvr-disable','game-bar-disable','hags-enable',
                'mmcss-games-scheduling-high','mmcss-games-gpu-priority','mmcss-network-throttle-off',
                'network-tcp-nodelay','network-disable-nagle-interfaces','power-ultimate-desktop',
                'power-throttling-off','processor-performance-boost','disable-game-dvr-fivem',
                'tool-memreduct-full','fivem-cache-clear','gta-fivem-texture-hints','game-gta-fivem-process-boost'
            )) { Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null }
            $sys = Get-S5SystemProfile
            if ($sys.RamGb -lt 16) { Invoke-S5Tweak -TweakId 'service-sysmain-disable' -ErrorAction SilentlyContinue | Out-Null }
            if ($sys.GpuVendor -eq 'NVIDIA') { Invoke-S5Tweak -TweakId 'gpu-nvidia-full-hint-pack' -ErrorAction SilentlyContinue | Out-Null }
            elseif ($sys.GpuVendor -eq 'AMD') { Invoke-S5Tweak -TweakId 'gpu-amd-full-hint-pack' -ErrorAction SilentlyContinue | Out-Null }
            Write-S5Log 'FiveM/GTA MAX pack complete — use Performance mode in FiveM, Ethernet, close Chrome' 'OK'
            break
        }
        'game-gta-fivem-process-boost' {
            . (Join-Path $script:Root 'Modules\Performance-S5.ps1')
            Invoke-S5FivemGtaProcessBoost
            break
        }
        'fivem-cache-clear' {
            . (Join-Path $script:Root 'Modules\Performance-S5.ps1')
            Clear-S5FivemCache
            break
        }
        'gta-fivem-texture-hints' {
            . (Join-Path $script:Root 'Modules\Performance-S5.ps1')
            Invoke-S5GtaFivemInGameHints
            break
        }
        'all-in-one-gaming-suite' {
            foreach ($id in @('tool-core-parking-off','tool-memreduct-full','tool-network-exitlag-style','device-max-safe-pack')) {
                Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
            }
            Write-S5Log 'All-in-one suite applied — reboot if prompted for svchost/services' 'OK'
            break
        }
        'win11-25h2-tune-pack' {
            foreach ($id in @('win11-widgets-off','win11-copilot-policy-off','storage-sense-off','hidden-tweak-menu-show-delay','startup-delay-zero')) {
                Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
            }
            break
        }
        'gta-single-player-max-pack' {
            foreach ($id in @('visual-performance-pack','fullscreen-optimizations-disable','tool-core-parking-off','game-dvr-disable','gta-fivem-texture-hints')) {
                Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
            }
            break
        }
        'fivem-roleplay-network-pack' {
            foreach ($id in @('tool-network-exitlag-style','delivery-optimization-upload-off','network-disable-teredo','timer-resolution-request')) {
                Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
            }
            break
        }
        'disable-game-dvr-fivem' {
            Invoke-S5Tweak -TweakId 'game-dvr-disable' | Out-Null
            Invoke-S5Tweak -TweakId 'game-bar-disable' | Out-Null
            Invoke-S5Tweak -TweakId 'gaming-disable-gamebar-presence' | Out-Null
            break
        }
        'fivem-ultimate-pack' {
            Invoke-S5Tweak -TweakId '5s-fivem-ultimate-safe-pack' | Out-Null
            break
        }
        'fivem-complete-pack' {
            Invoke-S5Tweak -TweakId '5s-fivem-ultimate-safe-pack' | Out-Null
            Write-S5Log 'FiveM complete (ULTIMATE safe): open FiveM FPS guide for ESC + GPU steps' 'INFO'
            break
        }
        'process-count-mega-pack' {
            foreach ($id in @(
                'process-hunter-ultra-safe','scheduled-tasks-bloat-disable','svchost-split-ram',
                'services-safe-tier','idle-process-optimizer','debloat-kill-processes',
                'tool-memreduct-full','disable-background-apps','disable-widgets-feed',
                'cleanup-temp-files','telemetry-diagtrack-disable','notifications-toast-off'
            )) { Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null }
            Write-S5Log 'Process MEGA done — REBOOT to merge svchost (often -20 to -40 processes)' 'WARN'
            break
        }
        'discord-optimize-pack' {
            . (Join-Path $script:Root 'Modules\Discord-S5.ps1')
            Invoke-S5DiscordOptimize -KeepStartup
            break
        }
        'summerhouse-latency-pack' {
            . (Join-Path $script:Root 'Modules\SummerHouse-S5.ps1')
            Invoke-S5SummerHouseLatencyPack
            break
        }
        'summerhouse-system-pack' {
            . (Join-Path $script:Root 'Modules\SummerHouse-S5.ps1')
            Invoke-S5SummerHouseSystemPack
            break
        }
        'summerhouse-power-pack' {
            . (Join-Path $script:Root 'Modules\SummerHouse-S5.ps1')
            Invoke-S5SummerHousePowerPack
            break
        }
        'summerhouse-fivem-pack' {
            . (Join-Path $script:Root 'Modules\SummerHouse-S5.ps1')
            Invoke-S5SummerHouseFivemPack
            break
        }
        'summerhouse-nvidia-safe-pack' {
            . (Join-Path $script:Root 'Modules\SummerHouse-S5.ps1')
            Invoke-S5SummerHouseNvidiaSafePack
            break
        }
        'summerhouse-mouse-keyboard-pack' {
            . (Join-Path $script:Root 'Modules\SummerHouse-S5.ps1')
            Invoke-S5SummerHouseMouseKeyboard
            break
        }
        'cpu-idle-fix-pack' {
            . (Join-Path $script:Root 'Modules\SummerHouse-S5.ps1')
            Invoke-S5CpuIdleFix
            break
        }
        'nvidia-driver-check-pack' {
            . (Join-Path $script:Root 'Modules\Nvidia-S5.ps1')
            Invoke-S5NvidiaDriverCheck
            break
        }
        '5s-nvidia-driver-upgrade-pack' {
            . (Join-Path $script:Root 'Modules\Nvidia-S5.ps1')
            Invoke-S5NvidiaDriverUpgrade
            break
        }
        '5s-transcend-v21-pack' {
            . (Join-Path $script:Root 'Modules\TranscendV21-S5.ps1')
            Invoke-S5TranscendV21
            break
        }
        '5s-ultimate-gaming-pack' {
            . (Join-Path $script:Root 'Modules\UltimateGaming-S5.ps1')
            Invoke-S5UltimateGaming
            break
        }
        '5s-network-turbo-pack' {
            . (Join-Path $script:Root 'Modules\NetworkTurbo-S5.ps1')
            Invoke-S5NetworkTurbo
            break
        }
        '5s-laptop-whisper-runtime-pack' {
            . (Join-Path $script:Root 'Modules\LaptopWhisperRuntime-S5.ps1')
            Invoke-S5LaptopWhisperRuntime
            break
        }
        '5s-system-polish-pack' {
            . (Join-Path $script:Root 'Modules\SystemPolish-S5.ps1')
            Invoke-S5SystemPolish
            break
        }
        'startup-trim-pack' {
            . (Join-Path $script:Root 'Modules\ProcessTrim-S5.ps1')
            Invoke-S5StartupTrim
            Invoke-S5KillOptionalBackground
            break
        }
        'process-extreme-idle-pack' {
            . (Join-Path $script:Root 'Modules\ProcessTrim-S5.ps1')
            $sys = Get-S5SystemProfile
            Invoke-S5Tweak -TweakId 'process-count-mega-pack' -ErrorAction SilentlyContinue | Out-Null
            Invoke-S5StartupTrim
            Invoke-S5KillOptionalBackground
            Invoke-S5OptionalServicesTrim -Aggressive:(-not $sys.IsLaptop)
            if (-not $sys.IsLaptop) {
                Invoke-S5Tweak -TweakId 'advanced-disable-search-indexing' -ErrorAction SilentlyContinue | Out-Null
            }
            Invoke-S5Tweak -TweakId 'disable-background-apps' -ErrorAction SilentlyContinue | Out-Null
            Write-S5Log 'Extreme idle: REBOOT now — then check Task Manager process count' 'WARN'
            Write-S5Log 'Target ~70-85 idle is realistic. Below ~65 usually needs breaking Windows features.' 'INFO'
            break
        }
        'browser-recommendation-pack' {
            $sys = Get-S5SystemProfile
            if ($sys.RamGb -lt 12) {
                Write-S5Log 'Browser: Brave or Firefox for lowest RAM. Edge + Sleeping tabs if you prefer Microsoft.' 'INFO'
            } elseif ($sys.IsLaptop -and $sys.RamGb -lt 16) {
                Write-S5Log 'Browser: Microsoft Edge with Sleeping tabs ON (best on your Windows build).' 'INFO'
            } else {
                Write-S5Log 'Browser: Microsoft Edge + Efficiency mode + Sleeping tabs. uBlock Origin optional.' 'INFO'
            }
            break
        }
        'brave-switch-pack' {
            . (Join-Path $script:Root 'Modules\Brave-S5.ps1')
            Invoke-S5BravePrepare | Out-Null
            Invoke-S5SetBraveDefaultBrowser
            break
        }
        '5s-edge-disable-pack' {
            . (Join-Path $script:Root 'Modules\Edge-S5.ps1')
            Invoke-S5EdgeRemoveComplete
            break
        }
        '5s-edge-remove-complete-pack' {
            . (Join-Path $script:Root 'Modules\Edge-S5.ps1')
            Invoke-S5EdgeRemoveComplete
            break
        }
        '5s-edge-annihilate-pack' {
            . (Join-Path $script:Root 'Modules\Edge-S5.ps1')
            Invoke-S5EdgeAnnihilate
            break
        }
        '5s-bloat-annihilator-pack' {
            . (Join-Path $script:Root 'Modules\BloatAnnihilator-S5.ps1')
            Invoke-S5BloatAnnihilator
            break
        }
        '5s-daily-renew-pack' {
            . (Join-Path $script:Root 'Modules\DailyRenew-S5.ps1')
            Invoke-S5DailyRenewPack
            break
        }
        '5s-native-omega-pack' {
            . (Join-Path $script:Root 'Modules\NativeEngine-S5.ps1')
            Invoke-S5NativeEngineOmega -Passes 20
            . (Join-Path $script:Root 'Modules\ProcessIntel-S5.ps1')
            for ($i = 0; $i -lt 6; $i++) { Invoke-S5ProcessIntelKill | Out-Null }
            break
        }
        'fivem-laptop-quiet-insane-pack' {
            . (Join-Path $script:Root 'Modules\FivemLaptop-S5.ps1')
            Invoke-S5FivemLaptopQuietInsane
            break
        }
        'windows-features-trim-pack' {
            foreach ($id in @(
                'win11-widgets-off','win11-copilot-policy-off','telemetry-disable-pack',
                'disable-widgets-feed','disable-xbox-background','storage-sense-off',
                'privacy-activity-history-off','disable-suggestions-settings','debloat-kill-processes'
            )) { Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null }
            Write-S5Log 'Windows features trim: widgets/Copilot/telemetry/Xbox background reduced' 'OK'
            break
        }
        'process-nuclear-idle-pack' {
            Invoke-S5Tweak -TweakId 'process-extreme-idle-pack' -ErrorAction SilentlyContinue | Out-Null
            Invoke-S5Tweak -TweakId 'windows-features-trim-pack' -ErrorAction SilentlyContinue | Out-Null
            Invoke-S5Tweak -TweakId 'brave-switch-pack' -ErrorAction SilentlyContinue | Out-Null
            Invoke-S5Tweak -TweakId 'startup-trim-pack' -ErrorAction SilentlyContinue | Out-Null
            Write-S5Log 'Nuclear idle complete — RESTART PC NOW, then check Task Manager' 'WARN'
            break
        }
        'laptop-daily-quiet-pack' {
            Invoke-S5Tweak -TweakId 'laptop-cool-and-quiet-plus' -ErrorAction SilentlyContinue | Out-Null
            break
        }
        'services-ultra-trim-pack' {
            . (Join-Path $script:Root 'Modules\ServicesUltra-S5.ps1')
            Invoke-S5ServicesUltraTrim
            break
        }
        'process-ultra-55-pack' {
            . (Join-Path $script:Root 'Modules\ProcessUltra-S5.ps1')
            Invoke-S5ProcessUltra55
            break
        }
        'windows-update-lock-pack' {
            . (Join-Path $script:Root 'Modules\WindowsUpdate-S5.ps1')
            Invoke-S5WindowsUpdateLock
            break
        }
        'windows-update-unlock-pack' {
            . (Join-Path $script:Root 'Modules\WindowsUpdate-S5.ps1')
            Invoke-S5WindowsUpdateUnlock
            break
        }
        'master-full-control-pack' {
            . (Join-Path $script:Root 'Modules\ProcessUltra-S5.ps1')
            Invoke-S5MasterFullControl
            break
        }
        'bios-guide-launch' {
            Write-S5Log 'Open BIOS guide from 5s Tweaks UI (BIOS OC Master button)' 'INFO'
            break
        }
        '5s-svchost-mega-pack' {
            . (Join-Path $script:Root 'Modules\SvchostMega-S5.ps1')
            Invoke-S5SvcHostMegaSplit -RamGb (Get-S5SystemProfile).RamGb
            Invoke-S5Tweak -TweakId 'svchost-split-ram' -ErrorAction SilentlyContinue | Out-Null
            break
        }
        '5s-process-50-pack' {
            . (Join-Path $script:Root 'Modules\ProcessUltra-S5.ps1')
            Invoke-S5Process50
            break
        }
        '5s-process-100-pack' {
            . (Join-Path $script:Root 'Modules\ProcessUltra100-S5.ps1')
            Invoke-S5ProcessUltra100
            break
        }
        '5s-process-70-pack' {
            . (Join-Path $script:Root 'Modules\ProcessUltra70-S5.ps1')
            Invoke-S5ProcessUltra70
            break
        }
        '5s-process-elite-55-pack' {
            . (Join-Path $script:Root 'Modules\ProcessElite55-S5.ps1')
            Invoke-S5ProcessElite55
            break
        }
        '5s-process-elite-48-pack' {
            . (Join-Path $script:Root 'Modules\ProcessElite55-S5.ps1')
            Invoke-S5ProcessElite48
            break
        }
        '5s-process-elite-42-pack' {
            . (Join-Path $script:Root 'Modules\ProcessProGamer-S5.ps1')
            Invoke-S5ProcessProGamer
            break
        }
        '5s-process-pro-gamer-pack' {
            . (Join-Path $script:Root 'Modules\ProcessProGamer-S5.ps1')
            Invoke-S5ProcessProGamer
            break
        }
        '5s-process-goat-pack' {
            . (Join-Path $script:Root 'Modules\ProcessZero-S5.ps1')
            Invoke-S5ProcessZero
            break
        }
        '5s-process-ascend-pack' {
            . (Join-Path $script:Root 'Modules\ProcessZero-S5.ps1')
            Invoke-S5ProcessZero
            break
        }
        '5s-process-zero-pack' {
            . (Join-Path $script:Root 'Modules\ProcessZero-S5.ps1')
            Invoke-S5ProcessZero
            break
        }
        '5s-process-null-pack' {
            . (Join-Path $script:Root 'Modules\ProcessNull-S5.ps1')
            Invoke-S5ProcessNull
            break
        }
        '5s-process-abyss-pack' {
            . (Join-Path $script:Root 'Modules\ProcessAbyss-S5.ps1')
            Invoke-S5ProcessAbyss
            break
        }
        '5s-process-real-opti-pack' {
            . (Join-Path $script:Root 'Modules\ProcessRealOpti-S5.ps1')
            Invoke-S5ProcessRealOpti
            break
        }
        '5s-debulk-ultra-pack' {
            . (Join-Path $script:Root 'Modules\DebulkUltra-S5.ps1')
            Invoke-S5DebulkUltra
            break
        }
        '5s-wifi-zero-ping-pack' {
            . (Join-Path $script:Root 'Modules\NetworkWifiZeroPing-S5.ps1')
            Invoke-S5WifiZeroPingPack
            break
        }
        '5s-network-adaptive-zero-ping-pack' {
            . (Join-Path $script:Root 'Modules\NetworkWifiZeroPing-S5.ps1')
            Invoke-S5NetworkAdaptiveZeroPing
            break
        }
        '5s-gaming-silent-thermal-pack' {
            . (Join-Path $script:Root 'Modules\GamingSilentThermal-S5.ps1')
            Invoke-S5GamingSilentThermal
            break
        }
        '5s-process-apex-pack' {
            . (Join-Path $script:Root 'Modules\ProcessApex-S5.ps1')
            Invoke-S5ProcessApex
            break
        }
        '5s-null-process-trim-pack' {
            . (Join-Path $script:Root 'Modules\ProcessNullTrim-S5.ps1')
            Invoke-S5ProcessNullTrim
            break
        }
        '5s-under-50-real-pack' {
            . (Join-Path $script:Root 'Modules\Under50Real-S5.ps1')
            Invoke-S5Under50Real
            break
        }
        '5s-microsoft-purge-pack' {
            . (Join-Path $script:Root 'Modules\MicrosoftPurge-S5.ps1')
            Invoke-S5MicrosoftPurge
            break
        }
        '5s-startup-annihilator-pack' {
            . (Join-Path $script:Root 'Modules\StartupAnnihilator-S5.ps1')
            Invoke-S5StartupAnnihilator
            break
        }
        '5s-defender-lean-pack' {
            . (Join-Path $script:Root 'Modules\DefenderLean-S5.ps1')
            Invoke-S5DefenderLean
            break
        }
        '5s-junk-annihilator-pack' {
            . (Join-Path $script:Root 'Modules\Under50Real-S5.ps1')
            Invoke-S5JunkAnnihilator
            break
        }
        '5s-ghost-process-kill-pack' {
            . (Join-Path $script:Root 'Modules\ProcessGhostHunter-S5.ps1')
            Invoke-S5GhostProcessHunter
            break
        }
        '5s-defender-off-max-pack' {
            . (Join-Path $script:Root 'Modules\DefenderLean-S5.ps1')
            Invoke-S5DefenderOffMax
            break
        }
        '5s-tamper-bypass-pack' {
            . (Join-Path $script:Root 'Modules\TamperBypass-S5.ps1')
            Invoke-S5TamperBypass
            break
        }
        '5s-non-essential-kill-pack' {
            . (Join-Path $script:Root 'Modules\NonEssentialKill-S5.ps1')
            Invoke-S5NonEssentialKill
            break
        }
        '5s-service-baseline-enforce-pack' {
            . (Join-Path $script:Root 'Modules\ServiceBaseline-S5.ps1')
            Invoke-S5ServiceBaselineEnforce
            break
        }
        '5s-start-menu-annihilator-pack' {
            . (Join-Path $script:Root 'Modules\StartMenuAnnihilator-S5.ps1')
            Invoke-S5StartMenuAnnihilator
            break
        }
        '5s-brave-only-browser-pack' {
            . (Join-Path $script:Root 'Modules\BrowserBraveOnly-S5.ps1')
            Invoke-S5BrowserBraveOnly
            break
        }
        '5s-camera-off-pack' {
            . (Join-Path $script:Root 'Modules\CameraOff-S5.ps1')
            Invoke-S5CameraOff
            break
        }
        '5s-deep-clean-max-pack' {
            . (Join-Path $script:Root 'Modules\DeepCleanMax-S5.ps1')
            Invoke-S5DeepCleanMax
            break
        }
        '5s-universal-max-pack' {
            . (Join-Path $script:Root 'Modules\UniversalMax-S5.ps1')
            Invoke-S5UniversalMaxOpti
            break
        }
        '5s-auto-heal-pack' {
            . (Join-Path $script:Root 'Modules\AutoHeal-S5.ps1')
            Invoke-S5AutoHeal -MaxPasses 3 -AggressiveServices
            break
        }
        '5s-feel-prime-pack' {
            . (Join-Path $script:Root 'Modules\FeelPrime-S5.ps1')
            Invoke-S5FeelPrime
            break
        }
        '5s-win11-slim-pack' {
            . (Join-Path $script:Root 'Modules\Win11Slim-S5.ps1')
            Invoke-S5Win11Slim
            break
        }
        '5s-pro-perf-pack' {
            . (Join-Path $script:Root 'Modules\PerfCore-S5.ps1')
            Invoke-S5PerfCore
            break
        }
        '5s-perf-core-pack' {
            . (Join-Path $script:Root 'Modules\PerfCore-S5.ps1')
            Invoke-S5PerfCore
            break
        }
        '5s-bloat-scrub-v5-pack' {
            . (Join-Path $script:Root 'Modules\BloatScrubV5-S5.ps1')
            Invoke-S5BloatScrubV5
            break
        }
        '5s-feel-ultra-pack' {
            . (Join-Path $script:Root 'Modules\FeelUltra-S5.ps1')
            Invoke-S5FeelUltra
            break
        }
        '5s-input-omega-pack' {
            foreach ($id in @('5s-mouse-keyboard-pack', 'disable-pointer-precision', 'timer-resolution-high', '5s-latency-pack')) {
                Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
            }
            Set-S5Reg -Path 'HKCU:\Control Panel\Desktop' -Name 'MenuShowDelay' -Value '0' -Type String -Backup
            Set-S5Reg -Path 'HKCU:\Control Panel\Mouse' -Name 'MouseHoverTime' -Value '8' -Type String -Backup
            Write-S5Log 'Input Omega applied' 'OK'
            break
        }
        '5s-desktop-snappy-pack' {
            foreach ($id in @('visual-performance-pack', 'disable-transparency-effects', 'hidden-tweak-menu-show-delay')) {
                Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
            }
            Set-S5Reg -Path 'HKCU:\Control Panel\Desktop' -Name 'AutoEndTasks' -Value '1' -Type String -Backup
            Set-S5Reg -Path 'HKCU:\Control Panel\Desktop' -Name 'HungAppTimeout' -Value '4000' -Type String -Backup
            Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' -Name 'SystemResponsiveness' -Value 0 -Backup
            Write-S5Log 'Desktop Snappy applied' 'OK'
            break
        }
        '5s-transcend-pack' {
            . (Join-Path $script:Root 'Modules\TranscendOpti-S5.ps1')
            Invoke-S5TranscendOpti
            break
        }
        '5s-win-perf-nexus-pack' {
            . (Join-Path $script:Root 'Modules\WinPerfNexus-S5.ps1')
            Invoke-S5WinPerfNexus
            break
        }
        '5s-singularity-pack' {
            . (Join-Path $script:Root 'Modules\SingularityOpti-S5.ps1')
            Invoke-S5SingularityOpti
            break
        }
        '5s-process-sentinel-pack' {
            . (Join-Path $script:Root 'Modules\ProcessSentinel-S5.ps1')
            Invoke-S5ProcessSentinelNow
            break
        }
        '5s-process-intel-audit-pack' {
            . (Join-Path $script:Root 'Modules\ProcessIntel-S5.ps1')
            Invoke-S5ProcessIntelAudit | Out-Null
            break
        }
        '5s-process-omniscient-pack' {
            . (Join-Path $script:Root 'Modules\ProcessIntel-S5.ps1')
            Invoke-S5ProcessOmniscientTrim
            break
        }
        '5s-apex-tyrant-pack' {
            . (Join-Path $script:Root 'Modules\ApexTyrant-S5.ps1')
            Invoke-S5ApexTyrantOpti
            break
        }
        '5s-gta-fivem-audio-repair-pack' {
            . (Join-Path $script:Root 'Modules\GtaFivemAudio-S5.ps1')
            Invoke-S5GtaFivemAudioRepair
            break
        }
        '5s-fivem-god-pack' {
            . (Join-Path $script:Root 'Modules\FivemGod-S5.ps1')
            Invoke-S5FivemGodMode
            break
        }
        '5s-laptop-desktop-max-pack' {
            foreach ($id in @(
                '5s-laptop-desktop-feel-pack', '5s-laptop-gaming-ac-pack',
                '5s-network-laptop-zero-latency-pack', '5s-cpu-park-gaming-pack',
                '5s-gaming-silent-thermal-pack', 'power-throttling-off', 'processor-performance-boost'
            )) { Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null }
            powercfg /setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c 2>$null | Out-Null
            Write-S5Log 'Laptop DESKTOP MAX — plug in charger for full FPS' 'OK'
            break
        }
        '5s-service-deep-audit-pack' {
            . (Join-Path $script:Root 'Modules\ServiceDeepAudit-S5.ps1')
            Invoke-S5ServiceDeepAudit -LaptopOnly
            Register-S5BloatGuardLogonTask
            break
        }
        '5s-network-laptop-zero-latency-pack' {
            . (Join-Path $script:Root 'Modules\NetworkLaptopZeroLatency-S5.ps1')
            Invoke-S5NetworkLaptopZeroLatency
            break
        }
        '5s-gatekeeper-opti-pack' {
            . (Join-Path $script:Root 'Modules\GatekeeperOpti-S5.ps1')
            Invoke-S5GatekeeperOpti
            break
        }
        '5s-hp-oem-trim-pack' {
            . (Join-Path $script:Root 'Modules\HpOemTrim-S5.ps1')
            Invoke-S5HpOemTrim | Out-Null
            break
        }
        '5s-space-max-pack' {
            . (Join-Path $script:Root 'Modules\SpaceMax-S5.ps1')
            Invoke-S5SpaceMaxCleanup
            break
        }
        '5s-ethernet-zero-ping-pack' {
            . (Join-Path $script:Root 'Modules\NetworkEthernetZeroPing-S5.ps1')
            Invoke-S5EthernetZeroPingPack
            break
        }
        '5s-ethernet-omega-pack' {
            . (Join-Path $script:Root 'Modules\NetworkEthernetOmega-S5.ps1')
            Invoke-S5EthernetOmegaCore
            break
        }
        '5s-pro-gamer-full-opti-pack' {
            . (Join-Path $script:Root 'Modules\AdaptiveOpti-S5.ps1')
            Invoke-S5AdaptiveFullOptiBase
            break
        }
        '5s-svchost-omega-pack' {
            . (Join-Path $script:Root 'Modules\SvchostMega-S5.ps1')
            Invoke-S5SvcHostOmegaSplit -RamGb (Get-S5SystemProfile).RamGb
            break
        }
        '5s-laptop-silent-whisper-pack' {
            . (Join-Path $script:Root 'Modules\LaptopSilent-S5.ps1')
            Invoke-S5LaptopSilentWhisper
            break
        }
        '5s-laptop-gaming-ac-pack' {
            . (Join-Path $script:Root 'Modules\LaptopSilent-S5.ps1')
            Invoke-S5LaptopGamingOnAc
            break
        }
        '5s-svchost-extreme-pack' {
            . (Join-Path $script:Root 'Modules\SvchostMega-S5.ps1')
            Invoke-S5SvcHostExtremeSplit -RamGb (Get-S5SystemProfile).RamGb
            break
        }
        '5s-svchost-ultra-pack' {
            . (Join-Path $script:Root 'Modules\SvchostMega-S5.ps1')
            Invoke-S5SvcHostUltraSplit -RamGb (Get-S5SystemProfile).RamGb
            break
        }
        '5s-pro-fortnite-pack' {
            . (Join-Path $script:Root 'Modules\GamingPro-S5.ps1')
            Invoke-S5ProFortnitePack
            break
        }
        '5s-pro-fivem-pack' {
            . (Join-Path $script:Root 'Modules\GamingPro-S5.ps1')
            Invoke-S5ProFivemPack
            break
        }
        '5s-pro-fivem-max-pack' {
            . (Join-Path $script:Root 'Modules\FivemMax-S5.ps1')
            Invoke-S5ProFivemMax
            break
        }
        '5s-nvidia-cleaner-pack' {
            . (Join-Path $script:Root 'Modules\NvidiaCleaner-S5.ps1')
            Invoke-S5NvidiaSafeCleaner
            break
        }
        '5s-summer-latency-pack' {
            . (Join-Path $script:Root 'Modules\SummerHouse-S5.ps1')
            Invoke-S5SummerHouseLatencyPack
            break
        }
        '5s-summer-system-pack' {
            . (Join-Path $script:Root 'Modules\SummerHouse-S5.ps1')
            Invoke-S5SummerHouseSystemPack
            break
        }
        '5s-summer-cleanup-pack' {
            . (Join-Path $script:Root 'Modules\SummerHouseInline-S5.ps1')
            Invoke-S5SummerHousePcCleanupInline
            break
        }
        '5s-services-restore-pack' {
            . (Join-Path $script:Root 'Modules\ServicesFix-S5.ps1')
            Invoke-S5RunUpdatedServicesBat
            break
        }
        '5s-enable-sysmain-pack' {
            . (Join-Path $script:Root 'Modules\ServicesFix-S5.ps1')
            Invoke-S5EnableSysMainOnly
            break
        }
        '5s-summer-pc-cleanup-pack' {
            . (Join-Path $script:Root 'Modules\SummerPcCleanup-S5.ps1')
            Invoke-S5SummerPcCleanup
            break
        }
        '5s-summer-all-regs-pack' {
            . (Join-Path $script:Root 'Modules\SummerPcCleanup-S5.ps1')
            Invoke-S5SummerImportAllRegs
            break
        }
        '5s-display-brightness-fix' {
            . (Join-Path $script:Root 'Modules\DisplayPersist-S5.ps1')
            Invoke-S5DisplayBrightnessFixPack
            break
        }
        '5s-display-preserve-pack' {
            . (Join-Path $script:Root 'Modules\DisplayPersist-S5.ps1')
            Invoke-S5DisplayPreservePack
            break
        }
        '5s-shell-nuke-pack' {
            . (Join-Path $script:Root 'Modules\ShellNuke-S5.ps1')
            Invoke-S5ShellNukeRegistry
            Invoke-S5KillShellBloatNow
            break
        }
        '5s-brand-new-pack' {
            . (Join-Path $script:Root 'Modules\BrandNew-S5.ps1')
            Invoke-S5BrandNewFeel
            break
        }
        '5s-junk-cleanup-pack' {
            . (Join-Path $script:Root 'Modules\JunkCleanup-S5.ps1')
            Invoke-S5JunkCleanupSafe
            break
        }
        '5s-latency-pack' {
            . (Join-Path $script:Root 'Modules\SummerHouse-S5.ps1')
            Invoke-S5LatencyPack
            break
        }
        '5s-system-pack' {
            . (Join-Path $script:Root 'Modules\SummerHouse-S5.ps1')
            Invoke-S5SystemPack
            break
        }
        '5s-power-pack' {
            . (Join-Path $script:Root 'Modules\SummerHouse-S5.ps1')
            Invoke-S5PowerPack
            break
        }
        '5s-fivem-pack' {
            . (Join-Path $script:Root 'Modules\SummerHouse-S5.ps1')
            Invoke-S5FivemPack
            break
        }
        '5s-fortnite-pack' {
            Invoke-S5Tweak -TweakId 'game-fortnite-max-pack' -ErrorAction SilentlyContinue | Out-Null
            Invoke-S5Tweak -TweakId '5s-latency-pack' -ErrorAction SilentlyContinue | Out-Null
            Invoke-S5Tweak -TweakId '5s-bottleneck-pack' -ErrorAction SilentlyContinue | Out-Null
            break
        }
        '5s-nvidia-safe-pack' {
            . (Join-Path $script:Root 'Modules\SummerHouse-S5.ps1')
            Invoke-S5NvidiaSafePack
            break
        }
        '5s-mouse-keyboard-pack' {
            . (Join-Path $script:Root 'Modules\SummerHouse-S5.ps1')
            Invoke-S5MouseKeyboardPack
            break
        }
        '5s-cpu-park-gaming-pack' {
            . (Join-Path $script:Root 'Modules\CpuParkOmega-S5.ps1')
            Invoke-S5CpuParkOmega
            break
        }
        '5s-cpu-park-omega-pack' {
            . (Join-Path $script:Root 'Modules\CpuParkOmega-S5.ps1')
            Invoke-S5CpuParkOmega
            break
        }
        '5s-cpu-park-quiet-pack' {
            powercfg /setactive 381b4222-f694-41f0-9685-ff5bb260df2e 2>$null | Out-Null
            powercfg -setacvalueindex SCHEME_CURRENT SUB_PROCESSOR PROCTHROTTLEMAX 88 2>$null | Out-Null
            powercfg -setactive SCHEME_CURRENT 2>$null | Out-Null
            Write-S5Log '5s: quiet CPU profile — use gaming unpark when playing' 'OK'
            break
        }
        '5s-bottleneck-pack' {
            foreach ($id in @('game-mode-enable','game-dvr-disable','game-bar-disable','hags-enable','fullscreen-optimizations-disable','mmcss-games-scheduling-high','windowed-games-optimization')) {
                Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
            }
            Write-S5Log '5s bottleneck pack applied' 'OK'
            break
        }
        '5s-network-zero-ping-pack' {
            . (Join-Path $script:Root 'Modules\Performance-S5.ps1')
            Invoke-S5NetworkExitLagStyle
            Invoke-S5Tweak -TweakId '5s-latency-pack' -ErrorAction SilentlyContinue | Out-Null
            break
        }
        '5s-network-ultra-pack' {
            . (Join-Path $script:Root 'Modules\NetworkUltra-S5.ps1')
            Invoke-S5NetworkUltra
            break
        }
        '5s-background-nuke-pack' {
            . (Join-Path $script:Root 'Modules\BackgroundNuke-S5.ps1')
            Invoke-S5BackgroundNuke
            break
        }
        '5s-unused-apps-pack' {
            . (Join-Path $script:Root 'Modules\UnusedApps-S5.ps1')
            Invoke-S5UnusedAppsTrim
            break
        }
        '5s-real-opti-pack' {
            . (Join-Path $script:Root 'Modules\UnusedApps-S5.ps1')
            Invoke-S5RealOpti
            break
        }
        '5s-full-device-opti-pack' {
            . (Join-Path $script:Root 'Modules\AdaptiveOpti-S5.ps1')
            Invoke-S5AdaptiveFullOptiBase
            break
        }
        '5s-adaptive-full-opti-pack' {
            . (Join-Path $script:Root 'Modules\AdaptiveOpti-S5.ps1')
            Invoke-S5AdaptiveFullOptiBase
            break
        }
        '5s-laptop-desktop-feel-pack' {
            . (Join-Path $script:Root 'Modules\DeviceMax-S5.ps1')
            Invoke-S5LaptopDesktopFeel
            break
        }
        '5s-desktop-max-pack' {
            . (Join-Path $script:Root 'Modules\DeviceMax-S5.ps1')
            Invoke-S5DesktopMaxBoost
            break
        }
        '5s-device-adaptive-max-pack' {
            . (Join-Path $script:Root 'Modules\DeviceMax-S5.ps1')
            Invoke-S5DeviceAdaptiveMax
            break
        }
        'timer-resolution-high' {
            Invoke-S5Tweak -TweakId 'timer-resolution-request' -ErrorAction SilentlyContinue | Out-Null
            break
        }
        '5s-ultimate-gaming-pack' {
            Invoke-S5Tweak -TweakId '5s-process-50-pack' -ErrorAction SilentlyContinue | Out-Null
            Invoke-S5Tweak -TweakId '5s-network-ultra-pack' -ErrorAction SilentlyContinue | Out-Null
            Invoke-S5Tweak -TweakId '5s-latency-pack' -ErrorAction SilentlyContinue | Out-Null
            Invoke-S5Tweak -TweakId '5s-system-pack' -ErrorAction SilentlyContinue | Out-Null
            Invoke-S5Tweak -TweakId '5s-power-pack' -ErrorAction SilentlyContinue | Out-Null
            Invoke-S5Tweak -TweakId '5s-bottleneck-pack' -ErrorAction SilentlyContinue | Out-Null
            $sys = Get-S5SystemProfile
            if ($sys.GpuVendor -match 'NVIDIA') {
                Invoke-S5Tweak -TweakId '5s-nvidia-safe-pack' -ErrorAction SilentlyContinue | Out-Null
                Invoke-S5Tweak -TweakId 'gpu-nvidia-full-hint-pack' -ErrorAction SilentlyContinue | Out-Null
            } elseif ($sys.GpuVendor -match 'AMD') {
                Invoke-S5Tweak -TweakId 'gpu-amd-full-hint-pack' -ErrorAction SilentlyContinue | Out-Null
            }
            if (-not $sys.IsLaptop) {
                Invoke-S5Tweak -TweakId '5s-cpu-park-gaming-pack' -ErrorAction SilentlyContinue | Out-Null
            }
            Write-S5Log '5s Ultimate gaming pack — reboot for process + GPU changes' 'WARN'
            break
        }
        'summerhouse-latency-pack' { Invoke-S5Tweak -TweakId '5s-latency-pack' | Out-Null; break }
        'summerhouse-system-pack' { Invoke-S5Tweak -TweakId '5s-system-pack' | Out-Null; break }
        'summerhouse-power-pack' { Invoke-S5Tweak -TweakId '5s-power-pack' | Out-Null; break }
        'summerhouse-fivem-pack' { Invoke-S5Tweak -TweakId '5s-fivem-pack' | Out-Null; break }
        'summerhouse-nvidia-safe-pack' { Invoke-S5Tweak -TweakId '5s-nvidia-safe-pack' | Out-Null; break }
        'summerhouse-mouse-keyboard-pack' { Invoke-S5Tweak -TweakId '5s-mouse-keyboard-pack' | Out-Null; break }
        'laptop-cool-and-quiet-plus' {
            Invoke-S5Tweak -TweakId 'laptop-quiet-cool-pack' | Out-Null
            Invoke-S5Tweak -TweakId 'startup-trim-pack' -ErrorAction SilentlyContinue | Out-Null
            Invoke-S5Tweak -TweakId 'disable-background-apps' -ErrorAction SilentlyContinue | Out-Null
            break
        }
        'laptop-quiet-cool-pack' {
            Invoke-S5FanQuietPack
            powercfg /setactive 381b4222-f694-41f0-9685-ff5bb260df2e 2>$null | Out-Null
            powercfg -setacvalueindex SCHEME_CURRENT SUB_PROCESSOR PROCTHROTTLEMAX 92 2>$null | Out-Null
            powercfg -setdcvalueindex SCHEME_CURRENT SUB_PROCESSOR PROCTHROTTLEMAX 55 2>$null | Out-Null
            powercfg -setdcvalueindex SCHEME_CURRENT SUB_PROCESSOR PROCTHROTTLEMIN 5 2>$null | Out-Null
            powercfg -setactive SCHEME_CURRENT 2>$null | Out-Null
            Invoke-S5Tweak -TweakId 'debloat-kill-processes' -ErrorAction SilentlyContinue | Out-Null
            Invoke-S5Tweak -TweakId 'disable-background-apps' -ErrorAction SilentlyContinue | Out-Null
            Write-S5Log 'Quiet laptop: fans should calm on battery. For FiveM FPS use charger + FiveM button (not quiet pack same session)' 'INFO'
            break
        }
        '5s-network-flat-zero-pack' {
            . (Join-Path $script:Root 'Modules\NetworkZeroPingMax-S5.ps1')
            Invoke-S5NetworkFlatZero
            break
        }
        '5s-pro-valorant-pack' {
            . (Join-Path $script:Root 'Modules\GameCompetitive-S5.ps1')
            Invoke-S5ProValorantPack
            break
        }
        '5s-pro-apex-pack' {
            . (Join-Path $script:Root 'Modules\GameCompetitive-S5.ps1')
            Invoke-S5ProApexPack
            break
        }
        '5s-pro-cs2-pack' {
            . (Join-Path $script:Root 'Modules\GameCompetitive-S5.ps1')
            Invoke-S5ProCs2Pack
            break
        }
        '5s-pro-cod-pack' {
            . (Join-Path $script:Root 'Modules\GameCompetitive-S5.ps1')
            Invoke-S5ProCodPack
            break
        }
        '5s-pro-roblox-pack' {
            . (Join-Path $script:Root 'Modules\GameCompetitive-S5.ps1')
            Invoke-S5ProRobloxPack
            break
        }
        '5s-pro-fortnite-max-pack' {
            . (Join-Path $script:Root 'Modules\GameCompetitive-S5.ps1')
            Invoke-S5ProFortniteMaxPack
            break
        }
        '5s-pro-fivem-max-pack' {
            . (Join-Path $script:Root 'Modules\GameCompetitive-S5.ps1')
            Invoke-S5ProFivemMaxPack
            break
        }
        '5s-unstoppable-feel-pack' {
            . (Join-Path $script:Root 'Modules\UnstoppableFeel-S5.ps1')
            Invoke-S5UnstoppableFeel
            break
        }
        '5s-session-hygiene-pack' {
            . (Join-Path $script:Root 'Modules\SessionHygiene-S5.ps1')
            Invoke-S5SessionHygieneMax
            break
        }
        '5s-office-annihilate-pack' {
            . (Join-Path $script:Root 'Modules\OfficeRemove-S5.ps1')
            Invoke-S5OfficeAnnihilate
            break
        }
        '5s-copilot-annihilate-pack' {
            . (Join-Path $script:Root 'Modules\CopilotAnnihilate-S5.ps1')
            Invoke-S5CopilotAnnihilate
            break
        }
        '5s-bloat-ultra-v17-pack' {
            Invoke-S5Tweak -TweakId '5s-bloat-ultra-v19-pack' -ErrorAction SilentlyContinue | Out-Null
            break
        }
        '5s-bloat-ultra-v19-pack' {
            foreach ($id in @(
                '5s-office-annihilate-pack', '5s-copilot-annihilate-pack', '5s-edge-annihilate-pack',
                'debloat-kill-processes', '5s-non-essential-kill-pack', '5s-ghost-process-kill-pack',
                '5s-background-nuke-pack', '5s-startup-annihilator-pack', '5s-microsoft-purge-pack'
            )) { Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null }
            . (Join-Path $script:Root 'Modules\NativeEngine-S5.ps1')
            Invoke-S5NativeEngineOmega -Passes 16 | Out-Null
            Write-S5Log 'Bloat ultra v19 — Office/Edge/Copilot + process trim' 'OK'
            break
        }
        '5s-bloat-ultra-v20-pack' {
            Invoke-S5Tweak -TweakId '5s-bloat-ultra-v19-pack' -ErrorAction SilentlyContinue | Out-Null
            Invoke-S5Tweak -TweakId '5s-under-10-quest-pack' -ErrorAction SilentlyContinue | Out-Null
            Write-S5Log 'Bloat ultra v20 — max removal + under-10 quest' 'OK'
            break
        }
        '5s-under-10-quest-pack' {
            . (Join-Path $script:Root 'Modules\Under10Quest-S5.ps1')
            Invoke-S5Under10Quest
            break
        }
        '5s-memory-flush-pack' {
            . (Join-Path $script:Root 'Modules\MemoryFlush-S5.ps1')
            Invoke-S5MemoryFlushMax
            break
        }
        '5s-memory-flush-v2-pack' {
            . (Join-Path $script:Root 'Modules\MemoryFlush-S5.ps1')
            Invoke-S5MemoryFlushMax
            break
        }
        '5s-memory-guard-pack' {
            . (Join-Path $script:Root 'Modules\MemoryGuard-S5.ps1')
            Invoke-S5MemoryGuardPack
            break
        }
        '5s-network-esports-pack' {
            . (Join-Path $script:Root 'Modules\NetworkEsports-S5.ps1')
            Invoke-S5NetworkEsports
            break
        }
        '5s-disk-insane-clean-pack' {
            . (Join-Path $script:Root 'Modules\DiskInsaneClean-S5.ps1')
            Invoke-S5DiskInsaneClean
            break
        }
        '5s-gpu-intel-guide' {
            . (Join-Path $script:Root 'Modules\Show-S5GpuGuide.ps1')
            Show-S5IntelGpuGuide
            break
        }
        '5s-gpu-amd-guide' {
            . (Join-Path $script:Root 'Modules\Show-S5GpuGuide.ps1')
            Show-S5AmdGpuGuide
            break
        }
        '5s-amd-gpu-tweaks-pack' {
            . (Join-Path $script:Root 'Modules\GpuAmd-S5.ps1')
            Invoke-S5GpuAmdTweaks
            break
        }
        '5s-network-insane-pack' {
            . (Join-Path $script:Root 'Modules\NetworkInsane-S5.ps1')
            Invoke-S5NetworkInsane
            break
        }
        '5s-runtime-trim-pack' {
            . (Join-Path $script:Root 'Modules\RuntimeTrim-S5.ps1')
            Invoke-S5RuntimeTrim
            break
        }
        '5s-gaming-focus-pack' {
            . (Join-Path $script:Root 'Modules\GamingFocus-S5.ps1')
            Invoke-S5GamingFocus
            break
        }
        default {
            Write-S5Log "Unknown tweak id: $TweakId" 'WARN'
            return $false
        }
    }
    return $true
}

function Set-S5DisplayApplyFlags {
    param(
        [bool]$PreserveMonitorLayout = $true,
        [bool]$RestoreBrightnessAfterOpti = $true
    )
    . (Join-Path $script:Root 'Modules\DisplayPersist-S5.ps1')
    New-Item -ItemType Directory -Path (Split-Path $script:PrefsFile -Parent) -Force | Out-Null
    $prefs = @{
        savedUtc = (Get-Date).ToUniversalTime().ToString('o')
        preserveMonitorLayout = $PreserveMonitorLayout
        restoreBrightnessAfterOpti = $RestoreBrightnessAfterOpti
        brightnessPercent = (Get-S5BrightnessPercent)
        machine = $env:COMPUTERNAME
    }
    $prefs | ConvertTo-Json | Set-Content $script:PrefsFile -Encoding UTF8
}

function Invoke-S5ApplyTweaks {
    param(
        [string[]]$TweakIds,
        [switch]$CreateRestorePoint,
        [switch]$PreserveDisplayUserPrefs,
        [switch]$PreserveMonitorLayout,
        [switch]$RestoreBrightnessAfterOpti
    )
    if ($PreserveDisplayUserPrefs) { $PreserveMonitorLayout = $true }
    Set-S5ApplySessionStart
    $script:S5AppliedRebootTweaks.Clear()
    $procAtStart = (Get-Process -ErrorAction SilentlyContinue).Count
    if ($PreserveMonitorLayout -or $RestoreBrightnessAfterOpti) {
        try {
            Set-S5DisplayApplyFlags -PreserveMonitorLayout:([bool]$PreserveMonitorLayout) `
                -RestoreBrightnessAfterOpti:([bool]$RestoreBrightnessAfterOpti)
            Backup-S5DisplayUserPrefs -IncludeBrightness:([bool]$RestoreBrightnessAfterOpti) `
                -IncludeMonitorLayout:([bool]$PreserveMonitorLayout)
            Write-S5Log 'Display backup before apply' 'INFO'
        } catch {
            Write-S5Log "Display backup: $_" 'WARN'
        }
    }
    if ($CreateRestorePoint) {
        if ($TweakIds -notcontains 'restore-point') {
            Invoke-S5Tweak -TweakId 'restore-point' | Out-Null
        }
    }
    $total = $TweakIds.Count
    $i = 0
    foreach ($id in $TweakIds) {
        $i++
        if ($script:ProgressCallback) { & $script:ProgressCallback ($i / $total) $id }
        if ($id -eq 'restore-point' -and $CreateRestorePoint) { continue }
        try {
            Write-S5Log "Applying [$i/$total]: $id"
            Invoke-S5Tweak -TweakId $id | Out-Null
            if (Test-S5RequiresReboot -TweakId $id) {
                if ($id -notin $script:S5AppliedRebootTweaks) { [void]$script:S5AppliedRebootTweaks.Add($id) }
            }
        } catch {
            Write-S5Log "Failed $id : $_" 'ERR'
        }
    }
    if ($script:S5AppliedRebootTweaks.Count -gt 0) {
        Write-S5Log "Reboot recommended for: $($script:S5AppliedRebootTweaks -join ', ')" 'WARN'
    }
    Write-S5Log 'Batch apply complete.' 'OK'
    if ($PreserveMonitorLayout -or $RestoreBrightnessAfterOpti) {
        try {
            . (Join-Path $script:Root 'Modules\DisplayPersist-S5.ps1')
            Restore-S5DisplayUserPrefs
            if ($PreserveMonitorLayout) { Register-S5DisplayPersistBootTask }
            Write-S5Log 'Display restore after apply complete' 'OK'
        } catch {
            Write-S5Log "Display restore: $_" 'WARN'
        }
    }
    try {
        . (Join-Path $script:Root 'Modules\AutoHeal-S5.ps1')
        Invoke-S5AutoHeal -MaxPasses 2 -AggressiveServices
    } catch {
        Write-S5Log "Auto-heal after apply: $_" 'WARN'
    }
    try {
        . (Join-Path $script:Root 'Modules\ApplyProof-S5.ps1')
        Invoke-S5ApplyProof -AppliedIds $TweakIds -ProcessBefore $procAtStart | Out-Null
    } catch {
        Write-S5Log "Apply proof: $_" 'WARN'
    }
    return @($script:S5AppliedRebootTweaks)
}

function Start-S5DelayedRestart {
    param([int]$Seconds = 5)
    Write-S5Log "Restart scheduled in $Seconds seconds. Run: shutdown /a to cancel." 'WARN'
    Start-Process -FilePath 'shutdown.exe' -ArgumentList '/r', '/t', "$Seconds", '/c', '5s Tweaks — restart to finish applying tweaks.' -WindowStyle Hidden
}
