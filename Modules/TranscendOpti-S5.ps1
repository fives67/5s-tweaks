$script:Root = $global:S5Root

function Invoke-S5TranscendOpti {
    Write-S5Log '╔══════════════════════════════════════════════════╗' 'WARN'
    Write-S5Log '║   5s TRANSCEND v20 — INSANE · MAX PERF             ║' 'WARN'
    Write-S5Log '╚══════════════════════════════════════════════════╝' 'WARN'

    $before = (Get-Process -ErrorAction SilentlyContinue).Count

    . (Join-Path $script:Root 'Modules\SessionHygiene-S5.ps1')
    Invoke-S5SessionHygieneMax

    . (Join-Path $script:Root 'Modules\DisplayPersist-S5.ps1')
    Invoke-S5DisplayPreservePack

    . (Join-Path $script:Root 'Modules\BloatAnnihilator-S5.ps1')
    Invoke-S5BloatAnnihilator

    . (Join-Path $script:Root 'Modules\NativeEngine-S5.ps1')
    Invoke-S5NativeEngineOmega -Passes 36 | Out-Null

    . (Join-Path $script:Root 'Modules\FeelUltra-S5.ps1')
    Invoke-S5FeelUltra

    . (Join-Path $script:Root 'Modules\UnstoppableFeel-S5.ps1')
    Invoke-S5UnstoppableFeel

    . (Join-Path $script:Root 'Modules\SingularityOpti-S5.ps1')
    Invoke-S5SingularityOpti

    . (Join-Path $script:Root 'Modules\WinPerfNexus-S5.ps1')
    Invoke-S5WinPerfNexus

    . (Join-Path $script:Root 'Modules\GatekeeperOpti-S5.ps1')
    Invoke-S5GatekeeperOpti

    . (Join-Path $script:Root 'Modules\AutoHeal-S5.ps1')
    Invoke-S5AutoHeal -MaxPasses 16 -AggressiveServices

    $perfIds = @(
        'mmcss-system-responsiveness-zero', 'mmcss-games-scheduling-high',
        'process-priority-separation-on', 'disable-dynamic-ticking',
        'power-throttling-off', 'processor-performance-boost',
        'network-gaming-full-pack', 'tool-network-exitlag-style',
        'network-disable-nagle-interfaces', 'delivery-optimization-upload-off',
        'visual-performance-pack', 'disable-transparency-effects',
        '5s-feel-prime-pack', '5s-network-esports-pack', '5s-network-insane-pack', '5s-input-omega-pack', '5s-desktop-snappy-pack',
        '5s-memory-guard-pack', '5s-cpu-park-omega-pack',
        '5s-latency-pack', '5s-mouse-keyboard-pack', '5s-cpu-park-gaming-pack',
        'game-mode-enable', 'hags-enable', 'timer-resolution-high',
        'disable-game-dvr-full', 'game-bar-disable', 'win11-widgets-off',
        'win11-copilot-policy-off', 'telemetry-diagtrack-disable',
        'focus-assist-always-off', 'usb-selective-suspend-off',
        'nvidia-low-latency-hint', 'startup-trim-pack', 'background-trim-safe',
        'disable-background-apps', 'memory-standby-clear', 'debloat-kill-processes',
        'scheduled-tasks-bloat-disable', 'services-safe-tier',
        '5s-null-process-trim-pack', '5s-hp-oem-trim-pack', '5s-ethernet-omega-pack',
        '5s-office-annihilate-pack', '5s-copilot-annihilate-pack', '5s-session-hygiene-pack',
        '5s-edge-annihilate-pack', '5s-microsoft-purge-pack', '5s-background-nuke-pack',
        '5s-shell-nuke-pack', '5s-startup-annihilator-pack', '5s-under-50-real-pack', '5s-under-10-quest-pack',
        '5s-debulk-ultra-pack', '5s-ghost-process-kill-pack', '5s-non-essential-kill-pack',
        '5s-junk-cleanup-pack', '5s-space-max-pack', '5s-deep-clean-max-pack',
        '5s-daily-renew-pack', '5s-bloat-annihilator-pack', '5s-process-omniscient-pack',
        'cleanup-temp-files', 'storage-sense-off', 'idle-process-optimizer',
        '5s-svchost-mega-pack', '5s-display-preserve-pack', '5s-display-brightness-fix'
    )
    foreach ($id in $perfIds) {
        Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
    }

    . (Join-Path $script:Root 'Modules\NetworkZeroPingMax-S5.ps1')
    Invoke-S5NetworkFlatZero

    Invoke-S5Tweak -TweakId '5s-bloat-ultra-v20-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId '5s-under-10-quest-pack' -ErrorAction SilentlyContinue | Out-Null

    foreach ($id in @('5s-fivem-ultimate-safe-pack', '5s-gta-fivem-audio-repair-pack')) {
        Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
    }

    $ramGb = 8
    try {
        . (Join-Path $script:Root 'Modules\SystemDetect.ps1')
        $ramGb = [int](Get-S5SystemProfile).RamGb
    } catch { }
    if ($ramGb -ge 12) {
        Invoke-S5Tweak -TweakId '5s-svchost-omega-pack' -ErrorAction SilentlyContinue | Out-Null
    }

    . (Join-Path $script:Root 'Modules\ProcessOmega-S5.ps1')
    Invoke-S5ProcessOmegaTrim | Out-Null

    . (Join-Path $script:Root 'Modules\Under50Real-S5.ps1')
    Invoke-S5KillWindowsBloatProcesses
    Invoke-S5SvchostMergeMax

    . (Join-Path $script:Root 'Modules\Edge-S5.ps1')
    Invoke-S5EdgeAnnihilate

    . (Join-Path $script:Root 'Modules\DailyRenew-S5.ps1')
    Invoke-S5DailyRenewPack

    . (Join-Path $script:Root 'Modules\ProcessSentinel-S5.ps1')
    Register-S5ProcessSentinelTask -IntervalMinutes 3 -Perpetual

    . (Join-Path $script:Root 'Modules\BootEnforce-S5.ps1')
    Register-S5BootEnforceSystemTask
    Register-S5BootEnforceRepeatTask

    Invoke-S5Tweak -TweakId '5s-runtime-trim-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId '5s-gaming-focus-pack' -ErrorAction SilentlyContinue | Out-Null

    Invoke-S5NativeEngineOmega -Passes 14 | Out-Null

    Restore-S5DisplayUserPrefs

    try {
        . (Join-Path $script:Root 'Modules\ApplyProof-S5.ps1')
        Invoke-S5ApplyProof -AppliedIds @('5s-transcend-pack') -ProcessBefore $before | Out-Null
    } catch { }

    $after = (Get-Process -ErrorAction SilentlyContinue).Count
    Write-S5Log "TRANSCEND v20: $before -> $after processes" 'OK'
    Write-S5Log 'UNDER 10 quest · Office/Edge/Copilot gone · ONE cold reboot' 'WARN'
}
