$script:Root = $global:S5Root

function Invoke-S5Win11Slim {
    Write-S5Log 'Win11 slim pack' 'INFO'

    $ids = @(
        'win11-widgets-off', 'win11-copilot-policy-off', 'disable-widgets-feed',
        'debloat-copilot-taskbar-off', 'debloat-startup-suggestions-off',
        'storage-sense-off', 'notifications-toast-off', 'focus-assist-always-off',
        'telemetry-diagtrack-disable', 'delivery-optimization-upload-off',
        'disable-background-apps', 'scheduled-tasks-bloat-disable'
    )
    foreach ($id in $ids) {
        Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
    }

    try {
        Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' -Name 'SystemPaneSuggestionsEnabled' -Value 0 -Backup
        Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' -Name 'SoftLandingEnabled' -Value 0 -Backup
        Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent' -Name 'DisableWindowsConsumerFeatures' -Value 1 -Backup
    } catch { }

    Write-S5Log 'Win11 slim done' 'OK'
}
