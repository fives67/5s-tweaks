$script:Root = $global:S5Root

function Invoke-S5UnstoppableFeel {
    Write-S5Log '=== 5s Unstoppable feel ===' 'INFO'
    $ids = @(
        'game-mode-enable', 'hags-enable', 'disable-game-dvr-full', 'game-bar-disable',
        'mmcss-system-responsiveness-zero', 'mmcss-games-scheduling-high', 'mmcss-network-throttle-off',
        'process-priority-separation-on', 'power-throttling-off', 'disable-pointer-precision',
        'timer-resolution-high', '5s-latency-pack', '5s-mouse-keyboard-pack',
        'focus-assist-always-off', 'visual-performance-pack', 'usb-selective-suspend-off',
        'processor-performance-boost', 'disable-dynamic-ticking', 'memory-standby-clear',
        '5s-network-flat-zero-pack', '5s-cpu-park-gaming-pack'
    )
    foreach ($id in $ids) {
        Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
    }
    powercfg /setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c 2>$null | Out-Null
    Write-S5Log 'Unstoppable feel applied — plug in laptop charger for max effect' 'OK'
}
