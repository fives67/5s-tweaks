$script:Root = $global:S5Root

function Invoke-S5NetworkEsports {
    Write-S5Log '=== Network ESPORTS (max stable low latency) ===' 'WARN'

    . (Join-Path $script:Root 'Modules\NetworkZeroPingMax-S5.ps1')
    Invoke-S5NetworkFlatZero -SkipInsaneExtras

    . (Join-Path $script:Root 'Modules\NetworkInsane-S5.ps1')
    Invoke-S5NetworkInsaneExtras

    $mm = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'
    Set-S5Reg -Path $mm -Name 'NetworkThrottlingIndex' -Value 0xffffffff -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path $mm -Name 'SystemResponsiveness' -Value 0 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path "$mm\Tasks\Games" -Name 'GPU Priority' -Value 8 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path "$mm\Tasks\Games" -Name 'Priority' -Value 6 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path "$mm\Tasks\Games" -Name 'Scheduling Category' -Value 'High' -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path "$mm\Tasks\Games" -Name 'SFIO Priority' -Value 'High' -Backup -ErrorAction SilentlyContinue

    netsh int tcp set global autotuninglevel=disabled 2>$null | Out-Null
    netsh int tcp set global congestionprovider=ctcp 2>$null | Out-Null
    netsh int tcp set global ecncapability=disabled 2>$null | Out-Null
    netsh int tcp set global timestamps=disabled 2>$null | Out-Null
    netsh int tcp set global initialRto=1000 2>$null | Out-Null

    Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object Status -eq 'Up' | ForEach-Object {
        try {
            Disable-NetAdapterPowerManagement -Name $_.Name -ErrorAction SilentlyContinue
            Set-NetAdapterAdvancedProperty -Name $_.Name -DisplayName 'Interrupt Moderation' -DisplayValue 'Disabled' -ErrorAction SilentlyContinue
            Set-NetAdapterAdvancedProperty -Name $_.Name -DisplayName 'Flow Control' -DisplayValue 'Disabled' -ErrorAction SilentlyContinue
        } catch { }
    }

    foreach ($dns in @(@('1.1.1.1','1.0.0.1'), @('9.9.9.9','149.112.112.112'))) {
        try {
            Get-DnsClientServerAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
                Where-Object { $_.ServerAddresses } |
                ForEach-Object { Set-DnsClientServerAddress -InterfaceIndex $_.InterfaceIndex -ServerAddresses $dns -ErrorAction SilentlyContinue }
            break
        } catch { }
    }

    Write-S5Log 'ESPORTS network on — use Ethernet; pick nearest game server for lowest ping' 'OK'
}
