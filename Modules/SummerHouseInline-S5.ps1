function Invoke-S5SummerHouseLatencyInline {
    Write-S5Log '5s Summer latency (inline) — network + input' 'INFO'
    Invoke-S5Tweak -TweakId 'network-disable-nagle-interfaces' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId '5s-network-ultra-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId '5s-latency-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId '5s-mouse-keyboard-pack' -ErrorAction SilentlyContinue | Out-Null
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' -Name 'NetworkThrottlingIndex' -Value 0xffffffff -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' -Name 'SystemResponsiveness' -Value 0 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games' -Name 'GPU Priority' -Value 8 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games' -Name 'Priority' -Value 6 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games' -Name 'Scheduling Category' -Value 'High' -Backup -ErrorAction SilentlyContinue
    Write-S5Log 'Summer latency inline complete' 'OK'
}

function Invoke-S5SummerHouseSystemInline {
    Write-S5Log '5s Summer system (inline) — debloat + services' 'INFO'
    Invoke-S5Tweak -TweakId 'telemetry-diagtrack-disable' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'advanced-disable-xbox-services' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'disable-background-apps' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'scheduled-tasks-bloat-disable' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'windows-features-trim-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId '5s-junk-cleanup-pack' -ErrorAction SilentlyContinue | Out-Null
    Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' -Name 'AppCaptureEnabled' -Value 0 -Backup -ErrorAction SilentlyContinue
    Write-S5Log 'Summer system inline complete' 'OK'
}

function Invoke-S5SummerHousePowerInline {
    Write-S5Log '5s Summer power (inline)' 'INFO'
    Invoke-S5Tweak -TweakId '5s-power-pack' -ErrorAction SilentlyContinue | Out-Null
    powercfg /setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c 2>$null | Out-Null
    powercfg -setacvalueindex SCHEME_CURRENT SUB_PROCESSOR PROCTHROTTLEMIN 100 2>$null | Out-Null
    powercfg -setactive SCHEME_CURRENT 2>$null | Out-Null
    Write-S5Log 'Summer power inline complete' 'OK'
}

function Invoke-S5SummerHousePcCleanupInline {
    Write-S5Log '5s Summer PC cleanup (inline)' 'INFO'
    Invoke-S5Tweak -TweakId '5s-junk-cleanup-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'debloat-kill-processes' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'memory-standby-clear' -ErrorAction SilentlyContinue | Out-Null
    Write-S5Log 'Summer cleanup inline complete' 'OK'
}
