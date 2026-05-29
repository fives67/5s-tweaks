$script:Root = $global:S5Root

function Invoke-S5GamingFocus {
    Write-S5Log 'Gaming focus pack' 'INFO'

    $ids = @(
        'game-mode-enable', 'hags-enable', 'disable-game-dvr-full', 'game-bar-disable',
        'fullscreen-optimizations-disable', 'windowed-games-optimization',
        'mmcss-games-scheduling-high', 'mmcss-system-responsiveness-zero',
        'timer-resolution-high', '5s-latency-pack', '5s-cpu-park-gaming-pack',
        'nvidia-low-latency-hint', 'power-throttling-off', 'disable-dynamic-ticking'
    )
    foreach ($id in $ids) {
        Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
    }

    Write-S5Log 'Gaming focus ready' 'OK'
}
