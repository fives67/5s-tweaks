function Invoke-S5ProcessUltra55 {
    Write-S5Log '=== Ultra 55 process trim ===' 'INFO'
    Invoke-S5Tweak -TweakId 'process-nuclear-idle-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'services-ultra-trim-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'process-count-mega-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'svchost-split-ram' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'scheduled-tasks-bloat-disable' -ErrorAction SilentlyContinue | Out-Null

    . (Join-Path $script:Root 'Modules\ProcessTrim-S5.ps1')
    Invoke-S5StartupTrim
    Invoke-S5KillOptionalBackground
    Invoke-S5OptionalServicesTrim -Aggressive

    $sys = Get-S5SystemProfile
    if (-not $sys.IsLaptop) {
        Invoke-S5Tweak -TweakId 'advanced-disable-search-indexing' -ErrorAction SilentlyContinue | Out-Null
    }

    Write-S5Log 'Ultra 55 complete — RESTART NOW. After reboot: Brave only, close Xbox/Teams. Target 55–70 idle.' 'WARN'
}

function Invoke-S5MasterFullControl {
    Write-S5Log '=== MASTER full control ===' 'WARN'
    Invoke-S5Tweak -TweakId '5s-process-50-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'windows-features-trim-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'brave-switch-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'fivem-laptop-quiet-insane-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'windows-update-lock-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'discord-optimize-pack' -ErrorAction SilentlyContinue | Out-Null
    Write-S5Log 'MASTER done — reboot twice (once after apply, again if updates were pending)' 'WARN'
}

function Invoke-S5Process50 {
    Write-S5Log '=== 5s Process 50 — maximum trim ===' 'INFO'
    Invoke-S5Tweak -TweakId '5s-svchost-mega-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'services-ultra-trim-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'process-count-mega-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId '5s-junk-cleanup-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId '5s-system-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'services-ultra-trim-pack' -ErrorAction SilentlyContinue | Out-Null
    . (Join-Path $script:Root 'Modules\BackgroundNuke-S5.ps1')
    Invoke-S5BackgroundNuke
    Write-S5Log '5s Process 50 done — RESTART PC NOW. Then scan. Close Edge/Xbox.' 'WARN'
}
