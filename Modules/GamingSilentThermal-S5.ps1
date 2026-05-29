function Invoke-S5GamingSilentThermal {
    $sys = Get-S5SystemProfile
    Write-S5Log '=== 5s Gaming SILENT thermal (quieter fans while playing) ===' 'WARN'

    Invoke-S5Tweak -TweakId 'thermal-quiet-fan-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'disable-background-apps' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'debloat-kill-processes' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'game-mode-enable' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'game-dvr-disable' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'game-bar-disable' -ErrorAction SilentlyContinue | Out-Null

    Disable-S5Service -Name 'SysMain'
    Disable-S5Service -Name 'DiagTrack'

    $highPerf = '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'
    powercfg /setactive $highPerf 2>$null | Out-Null
    powercfg -setacvalueindex $highPerf SUB_PROCESSOR PERFBOOSTMODE 1 2>$null | Out-Null
    powercfg -setacvalueindex $highPerf SUB_PROCESSOR PERFBOOSTPOL 50 2>$null | Out-Null
    powercfg -setacvalueindex $highPerf SUB_PROCESSOR SYSTEMCOOLINGPOLICY 1 2>$null | Out-Null
    powercfg -setacvalueindex $highPerf SUB_PROCESSOR PROCTHROTTLEMAX 100 2>$null | Out-Null

    if ($sys.IsLaptop) {
        . (Join-Path $script:Root 'Modules\LaptopSilent-S5.ps1')
        Invoke-S5LaptopGamingOnAc
        powercfg -setacvalueindex $highPerf SUB_PROCESSOR PERFBOOSTMODE 1 2>$null | Out-Null
        Write-S5Log 'Laptop: plugged in = max FPS with softer boost (less fan scream)' 'OK'
    }

    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling' -Name 'PowerThrottlingOff' -Value 1 -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKCU:\Software\Microsoft\GameBar' -Name 'AutoGameModeEnabled' -Value 1 -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKCU:\Software\Microsoft\GameBar' -Name 'AllowAutoGameMode' -Value 1 -ErrorAction SilentlyContinue

    Write-S5Log 'Gaming SILENT: background off, SysMain off, Game Mode on — fans should stay calmer' 'OK'
}
