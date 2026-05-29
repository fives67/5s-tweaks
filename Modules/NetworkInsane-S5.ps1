$script:Root = $global:S5Root

function Invoke-S5NetworkInsaneExtras {
    
    $tcpParams = 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters'
    foreach ($pair in @(
        @{ N = 'TcpAckFrequency'; V = 1 },
        @{ N = 'TCPNoDelay'; V = 1 },
        @{ N = 'TcpDelAckTicks'; V = 0 },
        @{ N = 'DefaultTTL'; V = 64 },
        @{ N = 'EnablePMTUDiscovery'; V = 1 },
        @{ N = 'EnablePMTUBHDetect'; V = 0 },
        @{ N = 'GlobalMaxTcpWindowSize'; V = 65535 },
        @{ N = 'TcpWindowSize'; V = 65535 }
    )) {
        try {
            if (-not (Test-Path $tcpParams)) { New-Item -Path $tcpParams -Force | Out-Null }
            Set-ItemProperty -Path $tcpParams -Name $pair.N -Value $pair.V -Type DWord -Force -ErrorAction SilentlyContinue
        } catch { }
    }

    Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object Status -eq 'Up' | ForEach-Object {
        try {
            Disable-NetAdapterPowerManagement -Name $_.Name -ErrorAction SilentlyContinue
            Set-NetAdapterAdvancedProperty -Name $_.Name -DisplayName 'Interrupt Moderation' -DisplayValue 'Disabled' -ErrorAction SilentlyContinue
        } catch { }
        foreach ($sub in 'DisableEEEP', 'EnableGreenEthernet', 'EnablePME', 'ReduceSpeedOnPowerDown') {
            try {
                Set-NetAdapterAdvancedProperty -Name $_.Name -DisplayName $sub -DisplayValue 'Disabled' -ErrorAction SilentlyContinue
            } catch { }
        }
    }

    
    try {
        Get-DnsClientServerAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
            Where-Object { $_.ServerAddresses } |
            ForEach-Object {
                Set-DnsClientServerAddress -InterfaceIndex $_.InterfaceIndex -ServerAddresses @('1.1.1.1', '1.0.0.1') -ErrorAction SilentlyContinue
            }
    } catch { }

    Write-S5Log 'Network INSANE extras applied' 'OK'
}

function Invoke-S5NetworkInsane {
    Write-S5Log '=== Network INSANE (full stack) ===' 'WARN'
    . (Join-Path $script:Root 'Modules\NetworkZeroPingMax-S5.ps1')
    Invoke-S5NetworkFlatZero -SkipInsaneExtras
    Invoke-S5NetworkInsaneExtras
}
