function Invoke-S5ProcessProGamer {
    Write-S5Log '=== 5s PRO GAMER process trim ===' 'WARN'

    . (Join-Path $script:Root 'Modules\ProcessElite55-S5.ps1')
    Invoke-S5ProcessElite55

    $proSvc = Join-Path $script:DataRoot 'services-elite-pro.json'
    if (Test-Path $proSvc) {
        $names = @(Get-Content $proSvc -Raw | ConvertFrom-Json)
        if ($names.Count -gt 0) {
            Invoke-S5DisableServicesFromList -Names $names
            Write-S5Log "PRO services: $($names.Count) extra disabled" 'OK'
        }
    }

    foreach ($id in @(
        'timer-resolution-high',
        'mmcss-system-responsiveness-zero',
        'process-priority-separation-on',
        'mmcss-games-scheduling-high',
        'game-mode-enable',
        '5s-summer-latency-pack',
        '5s-junk-cleanup-pack',
        'idle-process-optimizer',
        'process-hunter-ultra-safe'
    )) {
        Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
    }

    . (Join-Path $script:Root 'Modules\BackgroundNuke-S5.ps1')
    Invoke-S5KillBloatProcesses
    Invoke-S5KillOptionalBackground

    Write-S5Log 'PRO GAMER trim done — REBOOT mandatory · idle target ~28-48' 'WARN'
}
