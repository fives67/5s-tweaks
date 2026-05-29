function Get-S5ActiveWifiAdapter {
    Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object {
        $_.Status -eq 'Up' -and (
            $_.PhysicalMediaType -eq 'Native 802.11' -or
            $_.InterfaceDescription -match 'Wi-?Fi|Wireless|WLAN|802\.11' -or
            $_.Name -match 'Wi-?Fi|WLAN|Wireless'
        )
    } | Select-Object -First 1
}

function Save-S5WifiProfile {
    param([string]$AdapterName, [double]$LinkMbps)
    $dir = Join-Path $script:Root 'Config'
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    @{
        adapter = $AdapterName
        linkMbps = $LinkMbps
        wifi = $true
        tunedAt = (Get-Date).ToUniversalTime().ToString('o')
    } | ConvertTo-Json | Set-Content (Join-Path $dir 'network-wifi-profile.json') -Encoding UTF8
}

function Invoke-S5WifiZeroPingPack {
    Write-S5Log '=== 5s Wi-Fi ZERO-PING (auto-detected adapter) ===' 'WARN'

    $wifi = Get-S5ActiveWifiAdapter
    if (-not $wifi) {
        Write-S5Log 'No active Wi-Fi adapter — run Network ULTRA or plug Ethernet' 'WARN'
        Invoke-S5Tweak -TweakId '5s-network-ultra-pack' -ErrorAction SilentlyContinue | Out-Null
        return
    }

    $link = if ($wifi.LinkSpeed -gt 0) { [Math]::Round($wifi.LinkSpeed / 1000000.0, 1) } else { 0 }
    Save-S5WifiProfile -AdapterName $wifi.Name -LinkMbps $link
    Write-S5Log "Wi-Fi adapter: $($wifi.Name) · ~${link} Mbps link" 'OK'

    . (Join-Path $script:Root 'Modules\NetworkUltra-S5.ps1')
    Invoke-S5NetworkUltra
    . (Join-Path $script:Root 'Modules\Performance-S5.ps1')
    Invoke-S5NetworkExitLagStyle

    try {
        Disable-NetAdapterPowerManagement -Name $wifi.Name -ErrorAction SilentlyContinue | Out-Null
        Set-NetAdapterAdvancedProperty -Name $wifi.Name -RegistryKeyword '*EEE' -RegistryValue 0 -ErrorAction SilentlyContinue | Out-Null
        Set-NetAdapterAdvancedProperty -Name $wifi.Name -RegistryKeyword '*FlowControl' -RegistryValue 0 -ErrorAction SilentlyContinue | Out-Null
        Set-NetAdapterAdvancedProperty -Name $wifi.Name -RegistryKeyword '*InterruptModeration' -RegistryValue 0 -ErrorAction SilentlyContinue | Out-Null
        Set-NetAdapterAdvancedProperty -Name $wifi.Name -RegistryKeyword '*RoamingAggressiveness' -RegistryValue 1 -ErrorAction SilentlyContinue | Out-Null
    } catch {
        Write-S5Log "Wi-Fi NIC advanced props partial: $_" 'WARN'
    }

    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\WcmSvc\wifinetworkmanager\config' -Name 'AutoConnectAllowedOEM' -Value 0 -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\PolicyManager\default\WiFi\AllowWiFiHotSpotReporting' -Name 'value' -Value 0 -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\PolicyManager\default\WiFi\AllowAutoConnectToWiFiSenseHotspots' -Name 'value' -Value 0 -ErrorAction SilentlyContinue

    foreach ($id in @(
        '5s-network-zero-ping-pack', '5s-latency-pack', 'timer-resolution-high',
        'game-mode-enable', 'mmcss-games-scheduling-high', 'network-gaming-full-pack'
    )) {
        Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
    }

    try {
        Set-DnsClientServerAddress -InterfaceAlias $wifi.Name -ServerAddresses @('1.1.1.1', '1.0.0.1') -ErrorAction SilentlyContinue
        Write-S5Log 'DNS set to Cloudflare on Wi-Fi adapter' 'OK'
    } catch {
        Write-S5Log 'DNS manual: set 1.1.1.1 on your Wi-Fi adapter in Windows' 'INFO'
    }

    Write-S5Log 'Wi-Fi ZERO-PING complete — test in-game; use Ethernet for lowest ping if possible' 'OK'
}

function Invoke-S5NetworkAdaptiveZeroPing {
    $sys = Get-S5SystemProfile
    if ($sys.IsLaptop) {
        . (Join-Path $script:Root 'Modules\NetworkLaptopZeroLatency-S5.ps1')
        Invoke-S5NetworkLaptopZeroLatency
        return
    }
    if (Test-S5EthernetZeroPingQualified) {
        . (Join-Path $script:Root 'Modules\NetworkEthernetZeroPing-S5.ps1')
        Invoke-S5EthernetZeroPingPack
    } elseif (Get-S5ActiveWifiAdapter) {
        Invoke-S5WifiZeroPingPack
    } else {
        Invoke-S5Tweak -TweakId '5s-network-ultra-pack' -ErrorAction SilentlyContinue | Out-Null
        Invoke-S5Tweak -TweakId '5s-latency-pack' -ErrorAction SilentlyContinue | Out-Null
    }
}
