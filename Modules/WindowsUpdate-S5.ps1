function Invoke-S5WindowsUpdateLock {
    $au = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU'
    if (-not (Test-Path $au)) { New-Item -Path $au -Force | Out-Null }
    Set-S5Reg -Path $au -Name 'NoAutoUpdate' -Value 1 -Backup
    Set-S5Reg -Path $au -Name 'AUOptions' -Value 2 -Backup
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate' -Name 'SetDisableUXWUAccess' -Value 1 -Backup

    foreach ($svc in @('wuauserv', 'UsoSvc', 'WaaSMedicSvc')) {
        Disable-S5Service -Name $svc
    }
    try {
        Stop-Service -Name 'DoSvc' -Force -ErrorAction SilentlyContinue
        Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\DoSvc' -Name 'Start' -Value 4 -Type DWord -Force -ErrorAction SilentlyContinue
    } catch { }

    $tasks = @(
        '\Microsoft\Windows\WindowsUpdate\Scheduled Start',
        '\Microsoft\Windows\WindowsUpdate\sih',
        '\Microsoft\Windows\WindowsUpdate\sihboot',
        '\Microsoft\Windows\WindowsUpdate\UX\Scheduled Start'
    )
    foreach ($t in $tasks) {
        schtasks /Change /TN $t /Disable 2>$null | Out-Null
    }
    Write-S5Log 'Windows Update LOCKED — security patches paused until you run「Restore Windows Update」' 'WARN'
    Write-S5Log 'Manually check for updates monthly at Settings → Windows Update if you use this' 'INFO'
}

function Invoke-S5WindowsUpdateUnlock {
    $au = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU'
    foreach ($name in @('NoAutoUpdate', 'AUOptions')) {
        if (Test-Path $au) { Remove-ItemProperty -Path $au -Name $name -ErrorAction SilentlyContinue }
    }
    foreach ($svc in @('wuauserv', 'UsoSvc', 'WaaSMedicSvc', 'DoSvc')) {
        try {
            Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Services\$svc" -Name 'Start' -Value 3 -Type DWord -Force -ErrorAction SilentlyContinue
            Start-Service -Name $svc -ErrorAction SilentlyContinue
        } catch { }
    }
    Write-S5Log 'Windows Update services re-enabled — run Windows Update in Settings' 'OK'
}
