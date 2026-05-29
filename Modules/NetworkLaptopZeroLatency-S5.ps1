function Invoke-S5NetworkLaptopZeroLatency {
    $sys = Get-S5SystemProfile
    Write-S5Log '=== 5s Laptop ZERO-LATENCY network ===' 'WARN'

    . (Join-Path $script:Root 'Modules\NetworkWifiZeroPing-S5.ps1')
    if (Get-S5ActiveWifiAdapter) {
        Invoke-S5WifiZeroPingPack
    } else {
        Invoke-S5Tweak -TweakId '5s-network-ultra-pack' -ErrorAction SilentlyContinue | Out-Null
    }

    . (Join-Path $script:Root 'Modules\Performance-S5.ps1')
    Invoke-S5NetworkExitLagStyle

    netsh int tcp set global autotuninglevel=disabled 2>$null | Out-Null
    netsh int tcp set global congestionprovider=ctcp 2>$null | Out-Null
    netsh int tcp set global ecncapability=disabled 2>$null | Out-Null
    netsh int tcp set global timestamps=disabled 2>$null | Out-Null
    netsh int tcp set global rsc=disabled 2>$null | Out-Null
    netsh int tcp set heuristics disabled 2>$null | Out-Null

    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' -Name 'NetworkThrottlingIndex' -Value 0xffffffff -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' -Name 'SystemResponsiveness' -Value 0 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Games' -Name 'NetworkThrottlingIndex' -Value 0xffffffff -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Games' -Name 'GPU Priority' -Value 8 -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Games' -Name 'Priority' -Value 6 -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Games' -Name 'Scheduling Category' -Value 'High' -Type String -ErrorAction SilentlyContinue

    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters' -Name 'TCPNoDelay' -Value 1 -Backup
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters' -Name 'TcpAckFrequency' -Value 1 -Backup
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters' -Name 'TcpDelAckTicks' -Value 0 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters' -Name 'DefaultTTL' -Value 64 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters' -Name 'MaxUserPort' -Value 65534 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters' -Name 'TcpTimedWaitDelay' -Value 30 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\AFD\Parameters' -Name 'DefaultReceiveWindow' -Value 65535 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\AFD\Parameters' -Name 'DefaultSendWindow' -Value 65535 -Backup -ErrorAction SilentlyContinue

    Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Psched' -Name 'NonBestEffortLimit' -Value 0 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' -Name 'NoLazyMode' -Value 1 -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' -Name 'AlwaysOn' -Value 1 -ErrorAction SilentlyContinue

    foreach ($id in @(
        '5s-latency-pack', 'timer-resolution-high', 'game-mode-enable',
        'mmcss-games-scheduling-high', 'network-gaming-full-pack', 'game-cod-network-pack',
        'delivery-optimization-upload-off'
    )) {
        Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
    }

    $wifi = Get-S5ActiveWifiAdapter
    if ($wifi) {
        try {
            Set-DnsClientServerAddress -InterfaceAlias $wifi.Name -ServerAddresses @('1.1.1.1', '1.0.0.1') -ErrorAction SilentlyContinue
            Disable-NetAdapterPowerManagement -Name $wifi.Name -ErrorAction SilentlyContinue | Out-Null
            Disable-NetAdapterLso -Name $wifi.Name -ErrorAction SilentlyContinue | Out-Null
            Set-NetTCPSetting -SettingName internet -AutoTuningLevelLocal Disabled -ErrorAction SilentlyContinue | Out-Null
            Set-NetTCPSetting -SettingName internet -ScalingHeuristics Disabled -ErrorAction SilentlyContinue | Out-Null
        } catch { }
        Write-S5Log "Laptop Wi-Fi tuned: $($wifi.Name) — plug in charger for stable ping in games" 'OK'
    }

    if ($sys.IsLaptop) {
        powercfg -setacvalueindex SCHEME_CURRENT SUB_NONE NETWORKTHROTTLINGINDEX 0xffffffff 2>$null | Out-Null
        powercfg -setactive SCHEME_CURRENT 2>$null | Out-Null
    }

    Write-S5Log 'ZERO-LATENCY stack applied — ping still depends on ISP/server; local stack is maxed' 'OK'
}
