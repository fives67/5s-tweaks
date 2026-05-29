function Invoke-S5GatekeeperOpti {
    Write-S5Log '=== 5s Gatekeeper OPTI ===' 'WARN'

    foreach ($id in @(
        'startup-trim-pack',
        'svchost-split-ram',
        'background-trim-safe',
        'disable-background-apps',
        'disable-transparency-effects',
        'game-mode-enable',
        'process-priority-separation-on',
        'hags-enable',
        'memory-standby-clear',
        'tool-memreduct-full',
        'debloat-startup-suggestions-off',
        'focus-assist-always-off',
        'delivery-optimization-upload-off'
    )) {
        Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
    }

    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management' -Name 'DisablePagingExecutive' -Value 1 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management' -Name 'LargeSystemCache' -Value 0 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' -Name 'SystemResponsiveness' -Value 0 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games' -Name 'GPU Priority' -Value 8 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games' -Name 'Priority' -Value 6 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games' -Name 'Scheduling Category' -Value 'High' -Type String -Backup -ErrorAction SilentlyContinue

    Write-S5Log 'Gatekeeper stack complete — CPU unpark + memory trim in device pack' 'OK'
}
