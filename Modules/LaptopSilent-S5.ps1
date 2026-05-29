function Invoke-S5LaptopSilentWhisper {
    $sys = Get-S5SystemProfile
    if (-not $sys.IsLaptop) {
        Write-S5Log 'Laptop silent pack skipped — desktop detected' 'INFO'
        return
    }

    Write-S5Log '=== 5s Laptop SILENT — reduce buzzing when not gaming ===' 'INFO'

    Invoke-S5Tweak -TweakId 'thermal-quiet-fan-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'disable-background-apps' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'debloat-kill-processes' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'startup-trim-pack' -ErrorAction SilentlyContinue | Out-Null

    $balanced = '381b4222-f694-41f0-9685-ff5bb260df2e'
    $highPerf = '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'

    
    powercfg -setdcvalueindex $balanced SUB_PROCESSOR PROCTHROTTLEMAX 55 2>$null | Out-Null
    powercfg -setdcvalueindex $balanced SUB_PROCESSOR PROCTHROTTLEMIN 5 2>$null | Out-Null
    powercfg -setdcvalueindex $balanced SUB_PROCESSOR PERFBOOSTMODE 0 2>$null | Out-Null
    powercfg -setdcvalueindex $balanced SUB_PROCESSOR PERFBOOSTPOL 0 2>$null | Out-Null
    powercfg -setdcvalueindex $balanced SUB_PROCESSOR SYSTEMCOOLINGPOLICY 0 2>$null | Out-Null
    powercfg -setdcvalueindex $balanced SUB_SLEEP STANDBYIDLE 300 2>$null | Out-Null

    
    powercfg -setacvalueindex $highPerf SUB_PROCESSOR PROCTHROTTLEMAX 100 2>$null | Out-Null
    powercfg -setacvalueindex $highPerf SUB_PROCESSOR PERFBOOSTMODE 1 2>$null | Out-Null
    powercfg -setacvalueindex $highPerf SUB_PROCESSOR SYSTEMCOOLINGPOLICY 1 2>$null | Out-Null

    Disable-S5Service -Name 'SysMain'
    Disable-S5Service -Name 'DiagTrack'

    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling' -Name 'PowerThrottlingOff' -Value 0 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications' -Name 'GlobalUserDisabled' -Value 1 -Backup -ErrorAction SilentlyContinue

    try {
        $bat = Get-CimInstance -ClassName Win32_Battery -ErrorAction SilentlyContinue | Select-Object -First 1
        $onBattery = $bat -and $bat.BatteryStatus -in 1, 2, 3, 4, 5, 6, 7, 8, 9, 11
        if ($onBattery -and $bat.EstimatedChargeRemaining -ge 0) {
            powercfg /setactive $balanced 2>$null | Out-Null
            Write-S5Log 'On battery — Balanced quiet plan active' 'OK'
        } else {
            powercfg /setactive $highPerf 2>$null | Out-Null
            Write-S5Log 'On AC — High Performance kept for gaming' 'OK'
        }
    } catch {
        powercfg /setactive $highPerf 2>$null | Out-Null
    }

    Write-S5Log 'Silent: unplugged = quiet · plugged in = max FPS with PRO packs' 'OK'
}

function Invoke-S5LaptopGamingOnAc {
    $sys = Get-S5SystemProfile
    if (-not $sys.IsLaptop) { return }
    . (Join-Path $script:Root 'Modules\DeviceMax-S5.ps1')
    Invoke-S5LaptopDesktopFeel
    Invoke-S5Tweak -TweakId '5s-cpu-park-gaming-pack' -ErrorAction SilentlyContinue | Out-Null
    powercfg /setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c 2>$null | Out-Null
    Write-S5Log 'Laptop gaming AC — unparked CPU + High Performance' 'OK'
}
