function Invoke-S5LaptopDesktopFeel {
    $sys = Get-S5SystemProfile
    if (-not $sys.IsLaptop) {
        Write-S5Log 'Laptop pack skipped — desktop detected' 'INFO'
        return
    }
    Write-S5Log '=== 5s Laptop → Desktop feel ===' 'INFO'

    powercfg /duplicatescheme e9a42b02-d5df-448a-aa00-03f14749eb83 2>$null | Out-Null
    powercfg /setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c 2>$null | Out-Null
    powercfg /setacvalueindex SCHEME_CURRENT SUB_PROCESSOR PROCTHROTTLEMAX 100 2>$null | Out-Null
    powercfg /setacvalueindex SCHEME_CURRENT SUB_PROCESSOR PROCTHROTTLEMIN 100 2>$null | Out-Null
    powercfg /setacvalueindex SCHEME_CURRENT SUB_SLEEP STANDBYIDLE 0 2>$null | Out-Null
    powercfg /setacvalueindex SCHEME_CURRENT SUB_SLEEP HIBERNATEIDLE 0 2>$null | Out-Null
    powercfg /setactive SCHEME_CURRENT 2>$null | Out-Null

    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling' -Name 'PowerThrottlingOff' -Value 1 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' -Name 'HiberbootEnabled' -Value 0 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Power' -Name 'EnergyEstimationEnabled' -Value 0 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Power' -Name 'EventProcessorEnabled' -Value 0 -Backup -ErrorAction SilentlyContinue

    powercfg -setacvalueindex SCHEME_CURRENT SUB_USB USBSELECTIVESUSPEND 0 2>$null | Out-Null
    powercfg -setacvalueindex SCHEME_CURRENT SUB_PCIEXPRESS ASPM 0 2>$null | Out-Null
    powercfg -setactive SCHEME_CURRENT 2>$null | Out-Null

    Invoke-S5Tweak -TweakId 'disable-dynamic-ticking' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'mmcss-system-responsiveness-zero' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'timer-resolution-request' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId '5s-cpu-park-gaming-pack' -ErrorAction SilentlyContinue | Out-Null

    Write-S5Log 'Laptop: High Performance on AC, throttling off, USB/PCIe latency — plug in for max FPS' 'OK'
}

function Invoke-S5DesktopMaxBoost {
    $sys = Get-S5SystemProfile
    if ($sys.IsLaptop) {
        Write-S5Log 'Desktop max: partial (laptop) — use laptop pack' 'INFO'
    } else {
        Write-S5Log '=== 5s Desktop MAX boost ===' 'INFO'
    }

    powercfg /duplicatescheme e9a42b02-d5df-448a-aa00-03f14749eb83 2>$null | Out-Null
    $ultimate = powercfg /list 2>$null | Select-String 'Ultimate Performance'
    if ($ultimate) {
        $guid = ($ultimate -split '\s+')[3]
        if ($guid) { powercfg /setactive $guid 2>$null | Out-Null }
    } else {
        powercfg /setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c 2>$null | Out-Null
    }

    Invoke-S5Tweak -TweakId '5s-cpu-park-gaming-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'disable-dynamic-ticking' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'mmcss-system-responsiveness-zero' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'memory-standby-clear' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'tool-memreduct-full' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'hags-enable' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'process-priority-separation-on' -ErrorAction SilentlyContinue | Out-Null

    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl' -Name 'Win32PrioritySeparation' -Value 38 -Backup -ErrorAction SilentlyContinue
    Write-S5Log 'Desktop MAX: Ultimate performance, CPU unpark, RAM trim, max responsiveness' 'OK'
}

function Invoke-S5DeviceAdaptiveMax {
    $sys = Get-S5SystemProfile
    if ($sys.IsLaptop) {
        Invoke-S5LaptopDesktopFeel
    } else {
        Invoke-S5DesktopMaxBoost
    }
}
