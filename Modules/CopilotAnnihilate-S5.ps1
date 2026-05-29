$script:Root = $global:S5Root
$script:DataRoot = $global:S5DataRoot

function Stop-S5CopilotProcesses {
    foreach ($n in @(
        'Copilot', 'WindowsCopilot', 'Widgets', 'WidgetService', 'WebExperienceHost',
        'MicrosoftStartFeedProvider', 'SearchHost', 'StartMenuExperienceHost',
        'ShellExperienceHost', 'CrossDeviceResume', 'PhoneExperienceHost', 'PhoneLink'
    )) {
        Get-Process -Name $n -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    }
}

function Disable-S5CopilotServices {
    Get-Service -ErrorAction SilentlyContinue | Where-Object {
        $_.Name -match 'Copilot|Bing|Widget|WebExperience|CDP|CrossDevice|PhoneLink|Wpn|CDPSvc'
    } | ForEach-Object {
        Disable-S5Service -Name $_.Name -ErrorAction SilentlyContinue
    }
    foreach ($svc in @(
        'CDPSvc', 'CDPUserSvc', 'WpnService', 'WpnUserService', 'cbdhsvc',
        'BcastDVRUserService', 'MessagingService', 'PhoneSvc', 'RetailDemo',
        'DiagTrack', 'dmwappushservice', 'WSearch'
    )) {
        Disable-S5Service -Name $svc -ErrorAction SilentlyContinue
    }
}

function Remove-S5CopilotAppx {
    $patterns = @(
        'Microsoft.Copilot*', 'Microsoft.Windows.Copilot*', 'Microsoft.Bing*',
        'Microsoft.Widgets*', 'Microsoft.StartExperiencesApp', 'MicrosoftWindows.Client.WebExperience',
        'MicrosoftWindows.CrossDevice', 'Microsoft.YourPhone*', 'Microsoft.MicrosoftOfficeHub'
    )
    foreach ($pkg in Get-AppxPackage -AllUsers -ErrorAction SilentlyContinue) {
        $hit = $false
        foreach ($pat in $patterns) {
            if ($pkg.Name -like $pat) { $hit = $true; break }
        }
        if (-not $hit) { continue }
        if (Test-S5KeepPackage -PackageName $pkg.Name) { continue }
        try {
            Remove-AppxPackage -Package $pkg.PackageFullName -AllUsers -ErrorAction Stop
            Write-S5Log "Copilot/bloat Appx removed: $($pkg.Name)" 'OK'
        } catch { }
    }
}

function Set-S5CopilotKillPolicies {
    foreach ($id in @(
        'win11-copilot-policy-off', 'win11-widgets-off', 'telemetry-diagtrack-disable',
        'streamer-disable-notifications', 'focus-assist-always-off'
    )) {
        Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
    }
    $paths = @(
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot',
        'HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot',
        'HKLM:\SOFTWARE\Policies\Microsoft\Dsh'
    )
    foreach ($p in $paths) {
        if (-not (Test-Path $p)) { New-Item -Path $p -Force | Out-Null }
        Set-S5Reg -Path $p -Name 'TurnOffWindowsCopilot' -Value 1 -Backup -ErrorAction SilentlyContinue
    }
    if (-not (Test-Path 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh')) { New-Item -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh' -Force | Out-Null }
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh' -Name 'AllowNewsAndInterests' -Value 0 -Backup -ErrorAction SilentlyContinue
}

function Invoke-S5CopilotAnnihilate {
    Write-S5Log '=== COPILOT + WIDGETS ANNIHILATE ===' 'WARN'
    Stop-S5CopilotProcesses
    Disable-S5CopilotServices
    Set-S5CopilotKillPolicies
    Remove-S5CopilotAppx
    Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object {
        $_.TaskName -match 'Copilot|Bing|Widget|News|Feeds|Experience|CrossDevice|Phone Link'
    } | ForEach-Object {
        try {
            Disable-ScheduledTask -TaskName $_.TaskName -TaskPath $_.TaskPath -ErrorAction SilentlyContinue | Out-Null
            Unregister-ScheduledTask -TaskName $_.TaskName -TaskPath $_.TaskPath -Confirm:$false -ErrorAction SilentlyContinue | Out-Null
        } catch { }
    }
    Write-S5Log 'Copilot annihilate done — reboot for full effect' 'OK'
}
