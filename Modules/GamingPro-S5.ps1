function Invoke-S5ProFortnitePack {
    Write-S5Log '=== 5s PRO Fortnite ===' 'WARN'
    foreach ($id in @(
        '5s-fortnite-pack', 'fortnite-pro-pack', '5s-bottleneck-pack',
        'fullscreen-optimizations-disable', 'game-dvr-disable', 'game-bar-disable',
        '5s-network-flat-zero-pack', '5s-network-adaptive-zero-ping-pack', '5s-wifi-zero-ping-pack',
        '5s-network-ultra-pack', '5s-network-zero-ping-pack', '5s-latency-pack',
        '5s-gaming-silent-thermal-pack',
        '5s-summer-latency-pack', '5s-mouse-keyboard-pack', 'registry-gaming-tweaks-pack',
        'timer-resolution-high', 'mmcss-games-scheduling-high', 'process-priority-separation-on',
        'hags-enable', 'windowed-games-optimization'
    )) {
        Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
    }
    if ((Get-S5SystemProfile).GpuVendor -match 'NVIDIA') {
        Invoke-S5Tweak -TweakId 'gpu-nvidia-full-hint-pack' -ErrorAction SilentlyContinue | Out-Null
        Invoke-S5Tweak -TweakId '5s-nvidia-safe-pack' -ErrorAction SilentlyContinue | Out-Null
    }
    Write-S5Log 'PRO Fortnite ready — competitive + latency stack' 'OK'
}

function Invoke-S5ProFivemPack {
    . (Join-Path $script:Root 'Modules\FivemMax-S5.ps1')
    Invoke-S5ProFivemMax
}

function Invoke-S5ProGamingDuoPack {
    Invoke-S5ProFortnitePack
    Invoke-S5ProFivemPack
    Write-S5Log 'PRO Gaming duo (Fortnite + FiveM) complete' 'OK'
}
