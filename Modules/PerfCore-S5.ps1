$script:Root = $global:S5Root

function Invoke-S5PerfCore {
    Write-S5Log 'Perf core pack' 'INFO'

    $ids = @(
        'game-mode-enable', 'hags-enable', 'disable-game-dvr-full', 'game-bar-disable',
        'mmcss-system-responsiveness-zero', 'mmcss-games-scheduling-high',
        'process-priority-separation-on', 'power-throttling-off',
        'disable-dynamic-ticking', 'processor-performance-boost',
        'timer-resolution-high', '5s-latency-pack', '5s-mouse-keyboard-pack',
        '5s-cpu-park-gaming-pack', 'visual-performance-pack',
        'usb-selective-suspend-off', 'memory-standby-clear'
    )
    foreach ($id in $ids) {
        Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
    }

    powercfg /setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c 2>$null | Out-Null
    Write-S5Log 'Perf core done' 'OK'
}
