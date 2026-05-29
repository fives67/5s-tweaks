$script:Root = $global:S5Root

function Invoke-S5WinPerfNexus {
    Write-S5Log '=== WinPerf NEXUS (system responsiveness + network + CPU scheduling) ===' 'WARN'

    
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games' `
        -Name 'GPU Priority' -Value 8 -Type DWord -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games' `
        -Name 'Priority' -Value 6 -Type DWord -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games' `
        -Name 'Scheduling Category' -Value 'High' -Type String -Backup -ErrorAction SilentlyContinue

    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' `
        -Name 'SystemResponsiveness' -Value 0 -Type DWord -Backup
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' `
        -Name 'NetworkThrottlingIndex' -Value 0xffffffff -Type DWord -Backup

    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl' `
        -Name 'Win32PrioritySeparation' -Value 38 -Type DWord -Backup

    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management' `
        -Name 'LargeSystemCache' -Value 0 -Type DWord -Backup
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management' `
        -Name 'DisablePagingExecutive' -Value 0 -Type DWord -Backup

    
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\kernel' `
        -Name 'GlobalTimerResolutionRequests' -Value 1 -Type DWord -Backup -ErrorAction SilentlyContinue

    
    Set-S5Reg -Path 'HKCU:\System\GameConfigStore' -Name 'GameDVR_DXGIHonorFSEWindowsCompatible' -Value 1 -Type DWord -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKCU:\System\GameConfigStore' -Name 'GameDVR_FSEBehaviorMode' -Value 2 -Type DWord -Backup -ErrorAction SilentlyContinue

    
    powercfg /setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c 2>$null | Out-Null
    powercfg -setacvalueindex SCHEME_CURRENT SUB_PROCESSOR PROCTHROTTLEMIN 100 2>$null | Out-Null
    powercfg -setacvalueindex SCHEME_CURRENT SUB_PROCESSOR PROCTHROTTLEMAX 100 2>$null | Out-Null
    powercfg -setactive SCHEME_CURRENT 2>$null | Out-Null

    Write-S5Log 'WinPerf NEXUS applied — reboot for scheduling + power plan' 'OK'
}
