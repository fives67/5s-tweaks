function Invoke-S5ProcessAscend {
    Write-S5Log '=== 5s ASCEND process trim ===' 'WARN'

    . (Join-Path $script:Root 'Modules\ProcessGoat-S5.ps1')
    Invoke-S5ProcessGoat

    foreach ($id in @(
        'process-count-mega-pack',
        'process-hunter-ultra-safe',
        'idle-process-optimizer',
        'debloat-kill-processes',
        'disable-background-apps',
        'startup-trim-pack'
    )) {
        Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
    }

    $ascendSvc = Join-Path $script:DataRoot 'services-elite-ascend.json'
    if (Test-Path $ascendSvc) {
        $names = @(Get-Content $ascendSvc -Raw | ConvertFrom-Json)
        if ($names.Count -gt 0) {
            Invoke-S5DisableServicesFromList -Names $names
            Write-S5Log "ASCEND services: $($names.Count)" 'OK'
        }
    }

    Get-Process -ErrorAction SilentlyContinue | Where-Object {
        $_.ProcessName -match '^(YourPhone|PhoneExperienceHost|GameBar|SearchHost|Widgets|WidgetService|CrossDeviceResume|MicrosoftEdgeUpdate|EdgeUpdate)$'
    } | ForEach-Object {
        try { Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue } catch { }
    }

    if (Test-Path (Join-Path $script:Root 'Modules\ScheduledTasks-S5.ps1')) {
        . (Join-Path $script:Root 'Modules\ScheduledTasks-S5.ps1')
        Invoke-S5DisableBloatScheduledTasks | Out-Null
    }

    Write-S5Log 'ASCEND complete — REBOOT · idle target ~22–42' 'WARN'
}
