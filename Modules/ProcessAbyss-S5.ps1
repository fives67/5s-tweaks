function Invoke-S5ProcessAbyss {
    Write-S5Log '=== 5s ABYSS process trim (maximum) ===' 'WARN'

    . (Join-Path $script:Root 'Modules\ProcessNull-S5.ps1')
    Invoke-S5ProcessNull

    $merged = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($file in @(
        'services-elite-55.json', 'services-elite-zero.json', 'services-elite-ascend.json',
        'services-elite-pro.json', 'services-elite-ultra.json', 'services-elite-extra.json'
    )) {
        $path = Join-Path $script:DataRoot $file
        if (-not (Test-Path $path)) { continue }
        foreach ($n in @(Get-Content $path -Raw | ConvertFrom-Json)) {
            if ($n) { [void]$merged.Add([string]$n) }
        }
    }
    if ($merged.Count -gt 0) {
        Invoke-S5DisableServicesFromList -Names @($merged)
        Write-S5Log "ABYSS merged services disabled: $($merged.Count)" 'OK'
    }

    foreach ($svc in @('WSearch', 'SysMain', 'DiagTrack', 'dmwappushservice', 'MapsBroker', 'PcaSvc', 'WerSvc', 'TabletInputService')) {
        Disable-S5Service -Name $svc -ErrorAction SilentlyContinue
    }

    foreach ($id in @(
        'process-count-mega-pack', 'process-hunter-ultra-safe', 'services-aggressive-tier',
        '5s-svchost-extreme-pack', 'idle-process-optimizer', 'debloat-kill-processes'
    )) {
        Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
    }

    if (Test-Path (Join-Path $script:Root 'Modules\ScheduledTasks-S5.ps1')) {
        . (Join-Path $script:Root 'Modules\ScheduledTasks-S5.ps1')
        Invoke-S5DisableBloatScheduledTasks | Out-Null
    }

    $killExtra = @(
        'SearchHost', 'SearchIndexer', 'Widgets', 'WidgetService', 'GameBar', 'GameBarFTServer',
        'OneDrive', 'OneDriveStandaloneUpdater', 'PhoneExperienceHost', 'YourPhoneApp', 'CrossDeviceResume',
        'MicrosoftEdgeUpdate', 'msedgewebview2', 'Video.UI', 'GameBarPresenceWriter', 'backgroundTaskHost'
    )
    $listPath = Join-Path $script:DataRoot 'bloat-processes.json'
    if (Test-Path $listPath) {
        $killExtra += @(Get-Content $listPath -Raw | ConvertFrom-Json)
    }
    $killExtra = $killExtra | Select-Object -Unique
    foreach ($n in $killExtra) {
        if ($n -match '^(csrss|winlogon|explorer|dwm|sihost|taskhostw|powershell|5sTweaks)$') { continue }
        Get-Process -Name $n -ErrorAction SilentlyContinue | ForEach-Object {
            if (-not (Test-S5ProcessProtected $_)) {
                try { Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue } catch { }
            }
        }
    }

    Invoke-S5KillBloatProcesses

    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\WSearch' -Name 'Start' -Value 4 -Type DWord -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SysMain' -Name 'Start' -Value 4 -Type DWord -ErrorAction SilentlyContinue

    Write-S5Log 'ABYSS complete — REBOOT REQUIRED. Count drops after restart (not before).' 'WARN'
    Write-S5Log 'After reboot: idle often 35-55 on Win11, lower on Win10. Before reboot count stays high — normal.' 'WARN'
}
