function Invoke-S5ProcessUltra100 {
    Write-S5Log '=== 5s Process ULTRA 100 target ===' 'WARN'

    Invoke-S5Tweak -TweakId '5s-svchost-mega-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'process-ultra-55-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'services-ultra-trim-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'process-count-mega-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'scheduled-tasks-bloat-disable' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'debloat-kill-processes' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'disable-background-apps' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'disable-widgets-feed' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'telemetry-diagtrack-disable' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'notifications-toast-off' -ErrorAction SilentlyContinue | Out-Null

    . (Join-Path $script:Root 'Modules\ServicesUltra-S5.ps1')
    Invoke-S5ServicesUltraTrim

    $extraPath = Join-Path $script:DataRoot 'services-ultra-100.json'
    if (Test-Path $extraPath) {
        $extra = @(Get-Content $extraPath -Raw | ConvertFrom-Json)
        Invoke-S5DisableServicesFromList -Names $extra
        Write-S5Log "Extra services disabled: $($extra.Count)" 'OK'
    }

    . (Join-Path $script:Root 'Modules\BackgroundNuke-S5.ps1')
    Invoke-S5KillAllBackgroundBloat
    Invoke-S5DisableAllBackgroundApps
    Invoke-S5StartupNuke

    . (Join-Path $script:Root 'Modules\ProcessTrim-S5.ps1')
    Invoke-S5StartupTrim
    Invoke-S5KillOptionalBackground
    Invoke-S5OptionalServicesTrim -Aggressive

    $sys = Get-S5SystemProfile
    if (-not $sys.IsLaptop -or $sys.RamGb -ge 16) {
        Invoke-S5Tweak -TweakId 'advanced-disable-search-indexing' -ErrorAction SilentlyContinue | Out-Null
    }

    Invoke-S5Tweak -TweakId '5s-junk-cleanup-pack' -ErrorAction SilentlyContinue | Out-Null

    Write-S5Log 'Process ULTRA 100 done — MUST REBOOT. Close Edge/Xbox. Brave+Discord+Cursor open: ~80-110 is normal.' 'WARN'
}
