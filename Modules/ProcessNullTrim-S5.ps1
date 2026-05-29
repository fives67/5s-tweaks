$script:DataRoot = $global:S5DataRoot

function Invoke-S5ProcessNullTrim {
    Write-S5Log '=== 5s NULL process trim (extra targets) ===' 'WARN'
    $extra = @(
        'YourPhoneAppProxy', 'PhoneExperienceHost', 'GameBarPresenceWriter', 'GameBarFTServer',
        'Microsoft.SharePoint', 'OfficeClickToRun', 'OneDrive', 'MicrosoftEdgeUpdate',
        'Widgets', 'WidgetService', 'CrossDeviceResume', 'CrossDeviceService',
        'backgroundTaskHost', 'RuntimeBroker', 'ApplicationFrameHost',
        'SearchProtocolHost', 'SearchFilterHost', 'ShellExperienceHost'
    )
    $path = Join-Path $script:DataRoot 'bloat-processes-null.json'
    if (Test-Path $path) {
        foreach ($n in @(Get-Content $path -Raw | ConvertFrom-Json)) {
            if ($n) { $extra += [string]$n }
        }
    }
    $killed = 0
    foreach ($name in $extra | Select-Object -Unique) {
        if (Get-Command Test-S5KeepProcess -ErrorAction SilentlyContinue) {
            if (Test-S5KeepProcess -Name $name) { continue }
        }
        if ($name -match 'RuntimeBroker|ApplicationFrameHost|ShellExperienceHost') { continue }
        Get-Process -Name $name -ErrorAction SilentlyContinue | ForEach-Object {
            try {
                Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue
                $killed++
            } catch { }
        }
    }
  foreach ($id in @(
        'disable-widgets-feed', 'win11-widgets-off', 'notifications-toast-off',
        'disable-background-apps', 'telemetry-diagtrack-disable'
    )) {
        Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
    }
    Write-S5Log "NULL trim: stopped $killed extra processes (safe list respected)" 'OK'
}
