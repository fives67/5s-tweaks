function Invoke-S5ProcessNull {
    Write-S5Log '=== 5s NULL process trim (beyond ZERO) ===' 'WARN'

    . (Join-Path $script:Root 'Modules\ProcessZero-S5.ps1')
    Invoke-S5ProcessZero

    $tasks = @(
        '\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser',
        '\Microsoft\Windows\Application Experience\ProgramDataUpdater',
        '\Microsoft\Windows\Autochk\Proxy',
        '\Microsoft\Windows\Customer Experience Improvement Program\Consolidator',
        '\Microsoft\Windows\Customer Experience Improvement Program\UsbCeip',
        '\Microsoft\Windows\DiskDiagnostic\Microsoft-Windows-DiskDiagnosticDataCollector',
        '\Microsoft\Windows\Feedback\Siuf\DmClient',
        '\Microsoft\Windows\Maps\MapsUpdateTask',
        '\Microsoft\Windows\Shell\FamilySafetyMonitor',
        '\Microsoft\Windows\Shell\FamilySafetyRefreshTask'
    )
    foreach ($t in $tasks) {
        try { Disable-ScheduledTask -TaskPath $t -ErrorAction SilentlyContinue | Out-Null } catch { }
    }

    Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' -Name 'Start_TrackProgs' -Value 0 -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' -Name 'Start_TrackDocs' -Value 0 -ErrorAction SilentlyContinue

    Write-S5Log 'NULL complete — REBOOT · idle target ~16–32 processes' 'WARN'
}
