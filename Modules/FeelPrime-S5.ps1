$script:Root = $global:S5Root

function Invoke-S5FeelPrime {
    Write-S5Log 'Feel Prime pack' 'INFO'

    $core = @(
        'mmcss-system-responsiveness-zero', 'mmcss-games-scheduling-high', 'mmcss-network-throttle-off',
        'process-priority-separation-on', 'power-throttling-off', 'disable-dynamic-ticking',
        'processor-performance-boost', 'disable-pointer-precision', 'timer-resolution-high',
        'game-mode-enable', 'hags-enable', 'disable-game-dvr-full', 'game-bar-disable',
        'fullscreen-optimizations-disable', 'windowed-games-optimization',
        'visual-performance-pack', 'disable-transparency-effects',
        'focus-assist-always-off', 'usb-selective-suspend-off',
        '5s-latency-pack', '5s-mouse-keyboard-pack', '5s-cpu-park-gaming-pack',
        '5s-network-flat-zero-pack', '5s-network-insane-pack',
        'memory-standby-clear', 'startup-trim-pack', 'background-trim-safe',
        'disable-background-apps', 'nvidia-low-latency-hint'
    )
    foreach ($id in $core) {
        Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
    }

    $tweaks = @(
        @{ P = 'HKCU:\Control Panel\Desktop'; N = 'MenuShowDelay'; V = '0' },
        @{ P = 'HKCU:\Control Panel\Desktop'; N = 'AutoEndTasks'; V = '1' },
        @{ P = 'HKCU:\Control Panel\Desktop'; N = 'HungAppTimeout'; V = '4000' },
        @{ P = 'HKCU:\Control Panel\Desktop'; N = 'WaitToKillAppTimeout'; V = '4000' },
        @{ P = 'HKCU:\Control Panel\Mouse'; N = 'MouseHoverTime'; V = '8' },
        @{ P = 'HKLM:\SYSTEM\CurrentControlSet\Control'; N = 'WaitToKillServiceTimeout'; V = '4000' },
        @{ P = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'; N = 'NetworkThrottlingIndex'; V = 0xffffffff },
        @{ P = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'; N = 'SystemResponsiveness'; V = 0 }
    )
    foreach ($t in $tweaks) {
        try {
            if ($t.V -is [string]) {
                Set-S5Reg -Path $t.P -Name $t.N -Value $t.V -Type String -Backup
            } else {
                Set-S5Reg -Path $t.P -Name $t.N -Value $t.V -Backup
            }
        } catch { }
    }

    powercfg /setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c 2>$null | Out-Null
    powercfg -setacvalueindex scheme_current sub_processor PERFBOOSTMODE 2 2>$null | Out-Null
    powercfg -setactive scheme_current 2>$null | Out-Null

    Write-S5Log 'Feel Prime applied — reboot once for full effect' 'OK'
}
