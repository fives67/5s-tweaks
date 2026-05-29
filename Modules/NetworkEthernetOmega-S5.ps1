$script:Root = $global:S5Root

function Get-S5EthernetAdapters {
    Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object {
        $_.Status -eq 'Up' -and (
            $_.MediaType -match '802\.3|wired|Ethernet' -or
            $_.Name -match 'Ethernet|Realtek|Intel.*Ethernet|Killer|Ethernet'
        )
    }
}

function Set-S5InterfaceTcpLowLatency {
    param([string]$InterfaceGuid)
    if ([string]::IsNullOrWhiteSpace($InterfaceGuid)) { return }
    $base = "HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces\$InterfaceGuid"
    if (-not (Test-Path $base)) { return }
    Set-S5Reg -Path $base -Name 'TcpAckFrequency' -Value 1 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path $base -Name 'TCPNoDelay' -Value 1 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path $base -Name 'TcpDelAckTicks' -Value 0 -Backup -ErrorAction SilentlyContinue
}

function Invoke-S5EthernetOmegaCore {
    Write-S5Log '=== Ethernet OMEGA — competitive wired stack ===' 'WARN'

    . (Join-Path $script:Root 'Modules\Performance-S5.ps1')
    Invoke-S5NetworkExitLagStyle

    Invoke-S5Tweak -TweakId '5s-network-zero-ping-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId '5s-latency-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'network-gaming-full-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'network-disable-nagle-interfaces' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'network-dns-prefetch-off' -ErrorAction SilentlyContinue | Out-Null

    netsh int tcp set global autotuninglevel=disabled 2>$null | Out-Null
    netsh int tcp set global chimney=disabled 2>$null | Out-Null
    netsh int tcp set global rss=enabled 2>$null | Out-Null
    netsh int tcp set global timestamps=disabled 2>$null | Out-Null
    netsh int tcp set global ecncapability=disabled 2>$null | Out-Null
    netsh int tcp set global congestionprovider=ctcp 2>$null | Out-Null
    netsh int tcp set global dca=enabled 2>$null | Out-Null
    netsh int tcp set global netdma=enabled 2>$null | Out-Null
    netsh int tcp set global nonsackrttresiliency=disabled 2>$null | Out-Null
    netsh int tcp set global initialRto=1000 2>$null | Out-Null
    netsh int tcp set global maxsynretransmissions=2 2>$null | Out-Null

    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters' -Name 'TCPNoDelay' -Value 1 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters' -Name 'TcpAckFrequency' -Value 1 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters' -Name 'TcpDelAckTicks' -Value 0 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters' -Name 'DefaultTTL' -Value 64 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters' -Name 'EnablePMTUDiscovery' -Value 1 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters' -Name 'EnablePMTUBHDetect' -Value 0 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' -Name 'NetworkThrottlingIndex' -Value 0xffffffff -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' -Name 'SystemResponsiveness' -Value 0 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Psched' -Name 'NonBestEffortLimit' -Value 0 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\AFD\Parameters' -Name 'DefaultReceiveWindow' -Value 262144 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\AFD\Parameters' -Name 'DefaultSendWindow' -Value 262144 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\QoS' -Name 'Do not use NLA' -Value 1 -Backup -ErrorAction SilentlyContinue

    netsh interface teredo set state disabled 2>$null | Out-Null
    netsh interface isatap set state disabled 2>$null | Out-Null
    netsh winhttp set proxy proxy-server="" bypass-list="" 2>$null | Out-Null

    $ethCount = 0
    foreach ($adapter in Get-S5EthernetAdapters) {
        $ethCount++
        $name = $adapter.Name
        $idx = $adapter.ifIndex
        try {
            Disable-NetAdapterPowerManagement -Name $name -ErrorAction SilentlyContinue | Out-Null
            Disable-NetAdapterLso -Name $name -ErrorAction SilentlyContinue | Out-Null
            Disable-NetAdapterRsc -Name $name -ErrorAction SilentlyContinue | Out-Null
        } catch { }

        $keywords = @(
            @{ K = '*InterruptModeration'; V = 0 },
            @{ K = '*FlowControl'; V = 0 },
            @{ K = '*EEE'; V = 0 },
            @{ K = '*JumboPacket'; V = 0 },
            @{ K = '*RSS'; V = 1 },
            @{ K = '*NumRssQueues'; V = 4 },
            @{ K = '*ReceiveBuffers'; V = 2048 },
            @{ K = '*TransmitBuffers'; V = 2048 }
        )
        foreach ($kw in $keywords) {
            try {
                Set-NetAdapterAdvancedProperty -Name $name -RegistryKeyword $kw.K -RegistryValue $kw.V -ErrorAction SilentlyContinue | Out-Null
            } catch { }
        }

        try {
            Set-DnsClientServerAddress -InterfaceIndex $idx -ServerAddresses @('1.1.1.1', '1.0.0.1', '9.9.9.9') -ErrorAction SilentlyContinue
            Set-DnsClient -InterfaceIndex $idx -RegisterThisConnectionsAddress $false -ErrorAction SilentlyContinue
        } catch { }

        try {
            $ifAlias = (Get-NetIPInterface -InterfaceIndex $idx -AddressFamily IPv4 -ErrorAction SilentlyContinue).InterfaceAlias
            if ($ifAlias) {
                netsh interface ipv4 set subinterface "$ifAlias" mtu=1500 store=persistent 2>$null | Out-Null
            }
        } catch { }

        $guidPath = (Get-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Network\{4D36E972-E325-11CE-BFC1-08002BE10318}\$($adapter.InterfaceGuid)\Connection" -Name PnpInstanceID -ErrorAction SilentlyContinue)
        $regIf = Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces' -ErrorAction SilentlyContinue |
            Where-Object { $_.PSChildName -match $adapter.InterfaceGuid -or $_.PSChildName -match '-' } 
        foreach ($r in $regIf) {
            Set-S5InterfaceTcpLowLatency -InterfaceGuid $r.PSChildName
        }
    }

    ipconfig /flushdns 2>$null | Out-Null
    Clear-DnsClientCache -ErrorAction SilentlyContinue

    Write-S5Log "Ethernet OMEGA: tuned $ethCount wired adapter(s) — test in-game ping (server distance still applies)" 'OK'
}
