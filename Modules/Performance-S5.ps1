$script:Root = $global:S5Root
$script:DataRoot = $global:S5DataRoot

function Invoke-S5CoreParkingDisable {
    $scheme = 'SCHEME_CURRENT'
    $proc = 'SUB_PROCESSOR'
    $core = '54533251-82be-4824-96c1-47b60b740d00'
    
    powercfg -setacvalueindex $scheme $proc CPMINCORES 100 2>$null | Out-Null
    powercfg -setacvalueindex $scheme $proc CPMAXCORES 100 2>$null | Out-Null
    powercfg -setacvalueindex $scheme $proc PROCTHROTTLEMIN 100 2>$null | Out-Null
    powercfg -setacvalueindex $scheme $proc PROCTHROTTLEMAX 100 2>$null | Out-Null
    powercfg -setacvalueindex $scheme $proc CPMINCORES1 100 2>$null | Out-Null
    powercfg -setacvalueindex $scheme $proc CPMAXCORES1 100 2>$null | Out-Null
    
    powercfg -setacvalueindex $scheme $core 94d3a615-a899-4ac5-ae2b-8dc2f8b1bda3 0 2>$null | Out-Null
    powercfg -setacvalueindex $scheme $core 0cc5b647-1f2e-4b61-ac69-8e23f992c255 0 2>$null | Out-Null
    powercfg -setacvalueindex $scheme $core 0cc5b647-c1df-4637-891a-dec35c318583 0 2>$null | Out-Null
    powercfg -setacvalueindex $scheme $core be337238-0d82-4146-a960-4f3749a470a6 0 2>$null | Out-Null
    powercfg -setacvalueindex $scheme $core ea062031-0e34-4ff1-9b6d-eb1059334028 0 2>$null | Out-Null
    
    powercfg -setdcvalueindex $scheme $proc CPMINCORES 50 2>$null | Out-Null
    powercfg -setdcvalueindex $scheme $proc PROCTHROTTLEMIN 70 2>$null | Out-Null
    powercfg -setactive $scheme 2>$null | Out-Null
    powercfg /setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c 2>$null | Out-Null
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling' -Name 'PowerThrottlingOff' -Value 1 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\kernel' -Name 'GlobalTimerResolutionRequests' -Value 1 -Backup -ErrorAction SilentlyContinue
    Invoke-S5Tweak -TweakId 'disable-dynamic-ticking' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'processor-performance-boost' -ErrorAction SilentlyContinue | Out-Null
    Write-S5Log 'CPU unparked (AC) — all cores, boost on, parking off' 'OK'
}

function Invoke-S5MemReductFull {
    . (Join-Path $script:Root 'Modules\MemoryStandby-S5.ps1')
    Invoke-S5MemoryStandbyPurge -Mode max | Out-Null
}

function Invoke-S5NetworkExitLagStyle {
    Invoke-S5NetworkLatency
    Invoke-S5TweakInterfaceTcp

    netsh int tcp set global autotuninglevel=disabled 2>$null | Out-Null
    netsh int tcp set global chimney=disabled 2>$null | Out-Null
    netsh int tcp set global ecncapability=disabled 2>$null | Out-Null
    netsh int tcp set global rss=enabled 2>$null | Out-Null
    netsh int tcp set global timestamps=disabled 2>$null | Out-Null
    netsh int tcp set global initialRto=2000 2>$null | Out-Null
    netsh int tcp set global nonsackrttresiliency=disabled 2>$null | Out-Null

    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters' -Name 'TCPNoDelay' -Value 1 -Backup
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters' -Name 'TcpAckFrequency' -Value 1 -Backup
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters' -Name 'TcpDelAckTicks' -Value 0 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters' -Name 'DefaultTTL' -Value 64 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces' -Name 'TcpAckFrequency' -Value 1 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' -Name 'NetworkThrottlingIndex' -Value 0xffffffff -Backup
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' -Name 'SystemResponsiveness' -Value 0 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Psched' -Name 'NonBestEffortLimit' -Value 0 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\AFD\Parameters' -Name 'DefaultReceiveWindow' -Value 65535 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\AFD\Parameters' -Name 'DefaultSendWindow' -Value 65535 -Backup -ErrorAction SilentlyContinue

    Invoke-S5Tweak -TweakId 'network-dns-prefetch-off' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'delivery-optimization-upload-off' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'network-disable-nagle-interfaces' -ErrorAction SilentlyContinue | Out-Null

    netsh interface teredo set state disabled 2>$null | Out-Null
    netsh winhttp set proxy proxy-server="" bypass-list="" 2>$null | Out-Null

    Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object Status -eq 'Up' | ForEach-Object {
        try {
            Disable-NetAdapterLso -Name $_.Name -ErrorAction SilentlyContinue | Out-Null
            Set-NetAdapterAdvancedProperty -Name $_.Name -DisplayName 'Interrupt Moderation' -DisplayValue 'Disabled' -ErrorAction SilentlyContinue | Out-Null
            Set-DnsClientServerAddress -InterfaceIndex $_.ifIndex -ServerAddresses @('1.1.1.1', '1.0.0.1') -ErrorAction SilentlyContinue
        } catch { }
    }
    Write-S5Log '5s network PRO: ExitLag-style TCP, DNS 1.1.1.1, Nagle off, throttling off (not literal 0 ping — lowers delay)' 'OK'
}

function Invoke-S5FivemGtaProcessBoost {
    $names = @('FiveM', 'FiveM_GTAProcess', 'GTA5', 'GTAV')
    $boosted = 0
    foreach ($n in $names) {
        Get-Process -Name $n -ErrorAction SilentlyContinue | ForEach-Object {
            try {
                $_.PriorityClass = 'High'
                $boosted++
            } catch { }
        }
    }
    if ($boosted -gt 0) {
        Write-S5Log "Raised priority for $boosted FiveM/GTA process(es) — launch game first, then re-run if needed" 'OK'
    } else {
        Write-S5Log 'FiveM/GTA not running — start the game, then click FiveM MAX again for live priority boost' 'INFO'
    }
}

function Clear-S5FivemCache {
    $paths = @(
        "$env:LOCALAPPDATA\FiveM\FiveM.app\data\cache",
        "$env:LOCALAPPDATA\FiveM\FiveM.app\cache"
    )
    foreach ($p in $paths) {
        if (Test-Path $p) {
            Remove-Item "$p\*" -Recurse -Force -ErrorAction SilentlyContinue
            Write-S5Log "Cleared FiveM cache: $p"
        }
    }
}

function Invoke-S5GtaFivemInGameHints {
    $sys = Get-S5SystemProfile
    Write-S5Log 'GTA V / FiveM: Normal texture quality, MSAA off, VSync off, population/extended distance lowered in FiveM settings' 'INFO'
    if ($sys.GpuVendor -eq 'NVIDIA') {
        Write-S5Log 'NVIDIA: Shader Cache 10GB+, Low Latency On, Power Max Performance for GTA5.exe + FiveM.exe' 'INFO'
    }
    if ($sys.GpuVendor -eq 'AMD') {
        Write-S5Log 'AMD: Anti-Lag On, Radeon Chill Off, Texture Filtering Performance' 'INFO'
    }
    Write-S5Log 'FiveM: +set heapsize hint if RAM <16GB; use DirectX; disable NVE reshade while testing FPS' 'INFO'
}
