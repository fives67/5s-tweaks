$script:Root = $global:S5Root

function Invoke-S5UltimateGaming {
    foreach ($id in @(
        '5s-gaming-focus-pack', '5s-network-esports-pack', '5s-cpu-park-omega-pack', '5s-memory-guard-pack',
        'game-mode-enable', 'hags-enable', 'timer-resolution-high', '5s-latency-pack'
    )) {
        Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
    }
    Write-S5Log 'Ultimate gaming stack applied' 'OK'
}
