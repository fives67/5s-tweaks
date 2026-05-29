function Invoke-S5BrandNewFeel {
    Write-S5Log '=== 5s Brand-new feel ===' 'INFO'

    Invoke-S5Tweak -TweakId 'visual-performance-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'disable-transparency-effects' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'disable-suggestions-settings' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'disable-widgets-feed' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'notifications-toast-off' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'cleanup-temp-files' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'tool-memreduct-full' -ErrorAction SilentlyContinue | Out-Null

    Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' -Name 'TaskbarDa' -Value 0 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' -Name 'SubscribedContent-338389Enabled' -Value 0 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' -Name 'SubscribedContent-310093Enabled' -Value 0 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' -Name 'ShowTaskViewButton' -Value 0 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKCU:\Control Panel\Desktop' -Name 'MenuShowDelay' -Value '0' -Type String -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKCU:\Control Panel\Desktop' -Name 'DragFullWindows' -Value '1' -Type String -Backup -ErrorAction SilentlyContinue

    Write-S5Log 'Brand-new feel applied — clean UI, less clutter, temp cleared' 'OK'
}
