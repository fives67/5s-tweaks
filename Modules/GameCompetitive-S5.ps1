$script:Root = $global:S5Root

function Invoke-S5GameCompetitiveBase {
    param([string]$Label = 'Competitive')
    Write-S5Log "=== $Label base (Game Mode, DVR, network, MMCSS) ===" 'INFO'
    $base = @(
        'game-mode-enable', 'hags-enable', 'game-dvr-disable', 'game-bar-disable', 'disable-game-dvr-full',
        'fullscreen-optimizations-disable', 'mmcss-system-responsiveness-zero', 'mmcss-games-scheduling-high',
        'mmcss-network-throttle-off', 'process-priority-separation-on', 'power-throttling-off',
        'disable-pointer-precision', 'timer-resolution-high', '5s-latency-pack', '5s-mouse-keyboard-pack',
        'disable-background-apps', 'debloat-kill-processes', 'memory-standby-clear',
        'network-disable-nagle-interfaces', 'network-tcp-nodelay', 'network-tcp-ack-frequency',
        '5s-wifi-zero-ping-pack', '5s-ethernet-zero-ping-pack', '5s-ethernet-omega-pack',
        '5s-network-ultra-pack', '5s-network-zero-ping-pack'
    )
    foreach ($id in $base) {
        Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
    }
}

function Invoke-S5ProValorantPack {
    Write-S5Log '=== PRO Valorant ===' 'WARN'
    Invoke-S5GameCompetitiveBase -Label 'Valorant'
    foreach ($id in @(
        'game-valorant-pack', 'streamer-disable-notifications',
        'focus-assist-always-off', 'visual-performance-pack', 'nvidia-low-latency-hint',
        '5s-nvidia-safe-pack', '5s-cpu-park-gaming-pack'
    )) { Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null }
    Write-S5Log 'Valorant pack done — reboot once' 'OK'
}

function Invoke-S5ProApexPack {
    Write-S5Log '=== PRO Apex Legends ===' 'WARN'
    Invoke-S5GameCompetitiveBase -Label 'Apex'
    foreach ($id in @(
        'game-apex-pack', 'windowed-games-optimization',
        '5s-gaming-silent-thermal-pack', '5s-nvidia-safe-pack'
    )) { Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null }
    Write-S5Log 'Apex pack done' 'OK'
}

function Invoke-S5ProCs2Pack {
    Write-S5Log '=== PRO Counter-Strike 2 ===' 'WARN'
    Invoke-S5GameCompetitiveBase -Label 'CS2'
    foreach ($id in @(
        'game-cs2-low-latency-pack', 'win32-priority-separation',
        'background-trim-safe', '5s-nvidia-safe-pack', '5s-cpu-park-gaming-pack'
    )) { Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null }
    Write-S5Log 'CS2 pack done' 'OK'
}

function Invoke-S5ProCodPack {
    Write-S5Log '=== PRO Call of Duty ===' 'WARN'
    Invoke-S5GameCompetitiveBase -Label 'COD'
    foreach ($id in @(
        'game-cod-network-pack',
        '5s-nvidia-safe-pack', '5s-cpu-park-gaming-pack'
    )) { Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null }
    Write-S5Log 'COD pack done' 'OK'
}

function Invoke-S5ProRobloxPack {
    Write-S5Log '=== PRO Roblox ===' 'WARN'
    Invoke-S5GameCompetitiveBase -Label 'Roblox'
    foreach ($id in @(
        'game-roblox-priority-hint', '5s-laptop-desktop-feel-pack'
    )) { Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null }
    Write-S5Log 'Roblox pack done' 'OK'
}

function Invoke-S5ProFortniteMaxPack {
    Write-S5Log '=== PRO Fortnite MAX ===' 'WARN'
    Invoke-S5GameCompetitiveBase -Label 'Fortnite'
    foreach ($id in @(
        '5s-pro-fortnite-pack', '5s-fortnite-pack', 'fortnite-pro-pack', 'game-fortnite-max-pack',
        '5s-bottleneck-pack', '5s-gaming-silent-thermal-pack', 'gpu-nvidia-full-hint-pack'
    )) { Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null }
    Write-S5Log 'Fortnite MAX done' 'OK'
}

function Invoke-S5ProFivemMaxPack {
    Write-S5Log '=== PRO FiveM MAX ===' 'WARN'
    Invoke-S5GameCompetitiveBase -Label 'FiveM'
    foreach ($id in @(
        '5s-fivem-god-pack', '5s-fivem-ultimate-safe-pack',
        '5s-gta-fivem-audio-repair-pack', 'fivem-cache-clear', 'game-gta-fivem-process-boost'
    )) { Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null }
    Write-S5Log 'FiveM MAX done' 'OK'
}
