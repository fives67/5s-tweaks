function Invoke-S5AdaptiveFullOptiBase {
    $sys = Get-S5SystemProfile
    $build = [int]($sys.OsBuild)
    $isWin11 = $build -ge 22000
    $ram = [double]$sys.RamGb

    Write-S5Log "=== 5s FULL OPTI — PC BASE === build $build | Win11=$isWin11 | RAM ${ram}GB | Laptop=$($sys.IsLaptop)" 'WARN'

    Invoke-S5Tweak -TweakId 'restore-point' -ErrorAction SilentlyContinue | Out-Null

    . (Join-Path $script:Root 'Modules\Edge-S5.ps1')
    Invoke-S5EdgeRemoveComplete
    Invoke-S5Tweak -TweakId 'brave-switch-pack' -ErrorAction SilentlyContinue | Out-Null

    . (Join-Path $script:Root 'Modules\UnusedApps-S5.ps1')
    Invoke-S5UnusedAppsTrim

    . (Join-Path $script:Root 'Modules\BackgroundNuke-S5.ps1')
    Invoke-S5BackgroundNuke

    Invoke-S5Tweak -TweakId '5s-space-max-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId '5s-junk-cleanup-pack' -ErrorAction SilentlyContinue | Out-Null

    . (Join-Path $script:Root 'Modules\GatekeeperOpti-S5.ps1')
    Invoke-S5GatekeeperOpti

    Invoke-S5Tweak -TweakId '5s-svchost-omega-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId '5s-svchost-mega-pack' -ErrorAction SilentlyContinue | Out-Null

    . (Join-Path $script:Root 'Modules\NetworkWifiZeroPing-S5.ps1')
    Invoke-S5NetworkAdaptiveZeroPing

    Invoke-S5Tweak -TweakId '5s-latency-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId '5s-bottleneck-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'timer-resolution-high' -ErrorAction SilentlyContinue | Out-Null

    if ($isWin11) {
        Invoke-S5Tweak -TweakId 'windows-features-trim-pack' -ErrorAction SilentlyContinue | Out-Null
        if ($build -ge 22621) {
            Invoke-S5Tweak -TweakId 'win11-copilot-policy-off' -ErrorAction SilentlyContinue | Out-Null
        }
    } else {
        Invoke-S5Tweak -TweakId 'telemetry-diagtrack-disable' -ErrorAction SilentlyContinue | Out-Null
        Invoke-S5Tweak -TweakId 'disable-widgets-feed' -ErrorAction SilentlyContinue | Out-Null
    }

    Invoke-S5Tweak -TweakId '5s-system-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId '5s-power-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId '5s-mouse-keyboard-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'scheduled-tasks-bloat-disable' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'debloat-kill-processes' -ErrorAction SilentlyContinue | Out-Null

    . (Join-Path $script:Root 'Modules\DeviceMax-S5.ps1')
    Invoke-S5DeviceAdaptiveMax

    Invoke-S5Tweak -TweakId 'memory-standby-clear' -ErrorAction SilentlyContinue | Out-Null

    if ($sys.GpuVendor -match 'NVIDIA') {
        Invoke-S5Tweak -TweakId '5s-nvidia-safe-pack' -ErrorAction SilentlyContinue | Out-Null
    } elseif ($sys.GpuVendor -match 'AMD') {
        Invoke-S5Tweak -TweakId 'gpu-amd-full-hint-pack' -ErrorAction SilentlyContinue | Out-Null
    }

    Invoke-S5Tweak -TweakId 'advanced-disable-search-indexing' -ErrorAction SilentlyContinue | Out-Null
    if (-not $sys.IsLaptop) {
        Invoke-S5Tweak -TweakId '5s-cpu-park-gaming-pack' -ErrorAction SilentlyContinue | Out-Null
    } elseif ($ram -ge 16) {
        Invoke-S5Tweak -TweakId '5s-cpu-park-gaming-pack' -ErrorAction SilentlyContinue | Out-Null
    }

    Invoke-S5Tweak -TweakId 'visual-performance-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId '5s-brand-new-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'delivery-optimization-upload-off' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'discord-optimize-pack' -ErrorAction SilentlyContinue | Out-Null

    . (Join-Path $script:Root 'Modules\DisplayFix-S5.ps1')
    Invoke-S5RestoreDisplayBrightness

    if ($sys.IsLaptop) {
        . (Join-Path $script:Root 'Modules\LaptopSilent-S5.ps1')
        Invoke-S5LaptopSilentWhisper
    }

    Write-S5Log 'PRO GAMER PC BASE complete — add PRO Fortnite / PRO FiveM from Gaming tab' 'WARN'
    Write-S5Log 'REBOOT required (mandatory for process + SvcHost drop)' 'WARN'
}

function Invoke-S5AdaptiveFullOpti {
    Invoke-S5AdaptiveFullOptiBase
}
