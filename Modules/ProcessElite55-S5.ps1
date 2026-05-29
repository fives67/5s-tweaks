function Invoke-S5ProcessElite42 {
    Invoke-S5ProcessElite55
}

function Invoke-S5ProcessElite48 {
    Invoke-S5ProcessElite55
}

function Invoke-S5ProcessElite55 {
    Write-S5Log '=== 5s ELITE 42 — maximum process drop ===' 'WARN'

    . (Join-Path $script:Root 'Modules\Edge-S5.ps1')
    Invoke-S5EdgeRemoveComplete

    . (Join-Path $script:Root 'Modules\SvchostMega-S5.ps1')
    $ram = (Get-S5SystemProfile).RamGb
    Invoke-S5SvcHostOmegaSplit -RamGb $ram
    Invoke-S5SvcHostUltraSplit -RamGb $ram
    Invoke-S5SvcHostExtremeSplit -RamGb $ram
    Invoke-S5SvcHostMegaSplit -RamGb $ram

    . (Join-Path $script:Root 'Modules\ShellNuke-S5.ps1')
    Invoke-S5ShellNukeRegistry

    Invoke-S5Tweak -TweakId '5s-process-100-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'process-ultra-55-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'process-nuclear-idle-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'process-extreme-idle-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'process-count-mega-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'windows-features-trim-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'win11-widgets-off' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'win11-copilot-policy-off' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'advanced-disable-xbox-services' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'gaming-disable-gamebar-presence' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'game-dvr-disable' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'scheduled-tasks-bloat-disable' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'telemetry-diagtrack-disable' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'service-sysmain-disable' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'advanced-disable-search-indexing' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'advanced-disable-fast-startup' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'delivery-optimization-upload-off' -ErrorAction SilentlyContinue | Out-Null

    Invoke-S5Tweak -TweakId 'services-safe-tier' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'services-aggressive-tier' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'services-ultra-trim-pack' -ErrorAction SilentlyContinue | Out-Null

    $eliteSvc = Join-Path $script:DataRoot 'services-elite-55.json'
    $extraSvc = Join-Path $script:DataRoot 'services-elite-extra.json'
    $ultraSvc = Join-Path $script:DataRoot 'services-elite-ultra.json'
    $allSvc = [System.Collections.Generic.List[string]]::new()
    if (Test-Path $eliteSvc) { $allSvc.AddRange(@(Get-Content $eliteSvc -Raw | ConvertFrom-Json)) }
    if (Test-Path $extraSvc) { $allSvc.AddRange(@(Get-Content $extraSvc -Raw | ConvertFrom-Json)) }
    if (Test-Path $ultraSvc) { $allSvc.AddRange(@(Get-Content $ultraSvc -Raw | ConvertFrom-Json)) }
    if ($allSvc.Count -gt 0) {
        $unique = $allSvc | Select-Object -Unique
        Invoke-S5DisableServicesFromList -Names $unique
        Write-S5Log "ELITE services: $($unique.Count) disabled (55 + extra + ultra)" 'OK'
    }

    . (Join-Path $script:Root 'Modules\BackgroundNuke-S5.ps1')
    Invoke-S5BackgroundNuke
    Invoke-S5KillShellBloatNow

    . (Join-Path $script:Root 'Modules\ProcessTrim-S5.ps1')
    Invoke-S5StartupTrim
    Invoke-S5KillOptionalBackground
    Invoke-S5OptionalServicesTrim -Aggressive

    . (Join-Path $script:Root 'Modules\ShellNuke-S5.ps1')
    Invoke-S5DisableOptionalWindowsFeatures

    . (Join-Path $script:Root 'Modules\DiscordLean-S5.ps1')
    Invoke-S5DiscordLean
    . (Join-Path $script:Root 'Modules\CursorLean-S5.ps1')
    Invoke-S5CursorLean

    . (Join-Path $script:Root 'Modules\BrandNew-S5.ps1')
    Invoke-S5BrandNewFeel

    foreach ($svc in @('WSearch', 'SysMain', 'DoSvc', 'DiagTrack', 'MapsBroker')) {
        Disable-S5Service -Name $svc
    }

    Invoke-S5Tweak -TweakId 'debloat-kill-processes' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'process-hunter-ultra-safe' -ErrorAction SilentlyContinue | Out-Null

    Write-S5Log 'ELITE trim complete — REBOOT NOW (mandatory for SvcHost OMEGA merge)' 'WARN'
    Write-S5Log 'After reboot idle target ~35-55 | Discord+Cursor ~85-95' 'INFO'
}
