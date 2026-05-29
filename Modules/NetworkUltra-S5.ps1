function Invoke-S5NetworkUltra {
    Write-S5Log '=== 5s Network ULTRA ===' 'INFO'
    . (Join-Path $script:Root 'Modules\Performance-S5.ps1')
    Invoke-S5NetworkExitLagStyle

    Invoke-S5Tweak -TweakId 'network-gaming-full-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'game-cod-network-pack' -ErrorAction SilentlyContinue | Out-Null

    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Games' -Name 'GPU Priority' -Value 8 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Games' -Name 'Priority' -Value 6 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Games' -Name 'Scheduling Category' -Value 'High' -Backup -ErrorAction SilentlyContinue -Type String

    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\QoS' -Name 'Do not use NLA' -Value 1 -Backup -ErrorAction SilentlyContinue

    Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object Status -eq 'Up' | ForEach-Object {
        try {
            Disable-NetAdapterPowerManagement -Name $_.Name -ErrorAction SilentlyContinue | Out-Null
            Set-NetAdapterAdvancedProperty -Name $_.Name -RegistryKeyword '*EEE' -RegistryValue 0 -ErrorAction SilentlyContinue | Out-Null
            Set-NetAdapterAdvancedProperty -Name $_.Name -RegistryKeyword '*FlowControl' -RegistryValue 0 -ErrorAction SilentlyContinue | Out-Null
        } catch { }
    }

    Write-S5Log '5s Network ULTRA complete — test in-game ping; reboot if DNS changed' 'OK'
}
