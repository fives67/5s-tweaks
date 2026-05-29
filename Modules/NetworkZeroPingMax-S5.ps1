$script:Root = $global:S5Root

function Invoke-S5NetworkFlatZero {
    param([switch]$SkipInsaneExtras)
    Write-S5Log '=== Network FLAT ZERO (Wi-Fi + Ethernet max) ===' 'WARN'

    foreach ($id in @(
        '5s-wifi-zero-ping-pack', '5s-ethernet-omega-pack', '5s-ethernet-zero-ping-pack',
        '5s-network-zero-ping-pack', '5s-network-ultra-pack', '5s-latency-pack',
        'tool-network-exitlag-style', 'network-gaming-full-pack', 'network-disable-nagle-interfaces',
        'network-tcp-nodelay', 'network-tcp-ack-frequency', 'network-autotuning-disabled',
        'network-qos-disable', 'delivery-optimization-upload-off'
    )) {
        Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
    }

    . (Join-Path $script:Root 'Modules\NetworkWifiZeroPing-S5.ps1')
    if (Get-Command Invoke-S5WifiZeroPingPack -ErrorAction SilentlyContinue) {
        Invoke-S5WifiZeroPingPack -ErrorAction SilentlyContinue | Out-Null
    }

    . (Join-Path $script:Root 'Modules\NetworkEthernetZeroPing-S5.ps1')
    if (Get-Command Invoke-S5EthernetZeroPingPack -ErrorAction SilentlyContinue) {
        Invoke-S5EthernetZeroPingPack -ErrorAction SilentlyContinue | Out-Null
    }

    . (Join-Path $script:Root 'Modules\NetworkEthernetOmega-S5.ps1')
    if (Get-Command Invoke-S5EthernetOmegaCore -ErrorAction SilentlyContinue) {
        Invoke-S5EthernetOmegaCore -ErrorAction SilentlyContinue | Out-Null
    }

    $dns = @('1.1.1.1', '1.0.0.1', '8.8.8.8')
    foreach ($d in $dns) {
        try { Set-DnsClientServerAddress -AddressFamily IPv4 -ServerAddresses $dns -ErrorAction SilentlyContinue } catch { }
        break
    }

    netsh int tcp set global autotuninglevel=disabled 2>$null | Out-Null
    netsh int tcp set global chimney=disabled 2>$null | Out-Null
    netsh int tcp set global dca=enabled 2>$null | Out-Null
    netsh int tcp set global netdma=enabled 2>$null | Out-Null
    netsh int tcp set global ecncapability=disabled 2>$null | Out-Null
    netsh int tcp set global timestamps=disabled 2>$null | Out-Null
    netsh int tcp set global rss=enabled 2>$null | Out-Null

    Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' } | ForEach-Object {
        try {
            Disable-NetAdapterLso -Name $_.Name -IPv4 -IPv6 -ErrorAction SilentlyContinue
            Disable-NetAdapterRsc -Name $_.Name -ErrorAction SilentlyContinue
        } catch { }
    }

    if (-not $SkipInsaneExtras -and (Test-Path (Join-Path $script:Root 'Modules\NetworkInsane-S5.ps1'))) {
        . (Join-Path $script:Root 'Modules\NetworkInsane-S5.ps1')
        Invoke-S5NetworkInsaneExtras -ErrorAction SilentlyContinue | Out-Null
    }

    Write-S5Log 'FLAT ZERO applied — Ethernet when possible; reboot if adapter acts odd' 'OK'
}
