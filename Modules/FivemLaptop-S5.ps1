$script:Root = $global:S5Root

function Invoke-S5FivemLaptopQuietInsane {
    $sys = Get-S5SystemProfile

    . (Join-Path $script:Root 'Modules\FivemUltimate-S5.ps1')
    Invoke-S5FivemDisplaySafe
    Invoke-S5GtaSettingsSafeApply

    $core = @(
        'game-mode-enable', 'game-dvr-disable', 'game-bar-disable', 'hags-enable',
        'mmcss-games-scheduling-high', 'mmcss-games-gpu-priority',
        'mmcss-network-throttle-off', 'network-gaming-full-pack', 'disable-game-dvr-fivem',
        'fivem-cache-clear', 'debloat-kill-processes', 'memory-standby-clear',
        'visual-performance-pack', 'disable-transparency-effects', 'discord-optimize-pack',
        'timer-resolution-high', 'power-throttling-off'
    )
    foreach ($id in $core) { Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null }

    if ($sys.IsLaptop) {
        powercfg /setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c 2>$null | Out-Null
        powercfg -setacvalueindex SCHEME_CURRENT SUB_PROCESSOR PROCTHROTTLEMAX 100 2>$null | Out-Null
        powercfg -setacvalueindex SCHEME_CURRENT SUB_PROCESSOR PROCTHROTTLEMIN 100 2>$null | Out-Null
        powercfg -setactive SCHEME_CURRENT 2>$null | Out-Null
        Write-S5Log 'Laptop FiveM: 100% CPU on charger for max FPS (plug in)' 'OK'
    } else {
        Invoke-S5Tweak -TweakId 'power-ultimate-desktop' -ErrorAction SilentlyContinue | Out-Null
    }

    . (Join-Path $script:Root 'Modules\NetworkLaptopZeroLatency-S5.ps1')
    Invoke-S5NetworkLaptopZeroLatency -ErrorAction SilentlyContinue

    Write-S5Log 'FiveM laptop pack: SAFE display applied — no fullscreen-optimizations-disable' 'OK'
}
