function Invoke-S5ShellNukeRegistry {
    Write-S5Log '=== 5s Shell trim (Search/Widgets/Copilot off) ===' 'INFO'

    $policies = @(
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search'; Name = 'AllowCortana'; Value = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search'; Name = 'AllowSearchToUseLocation'; Value = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search'; Name = 'DisableWebSearch'; Value = 1 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search'; Name = 'ConnectedSearchUseWeb'; Value = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search'; Name = 'SearchboxTaskbarMode'; Value = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search'; Name = 'BingSearchEnabled'; Value = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search'; Name = 'CortanaConsent'; Value = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'ShowCopilotButton'; Value = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'TaskbarDa'; Value = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'TaskbarMn'; Value = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh'; Name = 'AllowNewsAndInterests'; Value = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Copilot'; Name = 'TurnOffWindowsCopilot'; Value = 1 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR'; Name = 'AppCaptureEnabled'; Value = 0 },
        @{ Path = 'HKCU:\System\GameConfigStore'; Name = 'GameDVR_Enabled'; Value = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR'; Name = 'AllowGameDVR'; Value = 0 }
    )

    foreach ($p in $policies) {
        if (-not (Test-Path $p.Path)) { New-Item -Path $p.Path -Force | Out-Null }
        Set-S5Reg -Path $p.Path -Name $p.Name -Value $p.Value -Backup -ErrorAction SilentlyContinue
    }

    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows Search' -Name 'SetupCompletedSuccessfully' -Value 0 -Backup -ErrorAction SilentlyContinue
    Write-S5Log 'Shell policies applied — reboot required' 'OK'
}

function Invoke-S5KillShellBloatNow {
    $kill = @(
        'SearchApp', 'SearchHost', 'SearchIndexer', 'SearchProtocolHost', 'SearchFilterHost',
        'WidgetService', 'Widgets', 'GameBar', 'GameBarFTServer', 'GameBarPresenceWriter',
        'Copilot', 'Microsoft.Copilot', 'PhoneExperienceHost', 'YourPhone', 'CrossDeviceService',
        'CrossDeviceResume', 'WidgetBoard', 'StartMenuExperienceHost', 'ShellExperienceHost',
        'LockApp', 'TextInputHost', 'Video.UI', 'Microsoft.Photos', 'OneDrive', 'OneDriveStandaloneUpdater',
        'ms-teams', 'Teams', 'SkypeApp', 'Clipchamp', 'Cortana', 'NewsAndInterests'
    )
    $n = 0
    foreach ($name in $kill) {
        if (Get-Command Test-S5KeepProcess -ErrorAction SilentlyContinue) {
            if (Test-S5KeepProcess -Name $name) { continue }
        }
        Get-Process -Name $name -ErrorAction SilentlyContinue | ForEach-Object {
            try { Stop-Process -Id $_.Id -Force -ErrorAction Stop; $n++ } catch { }
        }
    }
    Write-S5Log "Shell bloat stopped now: $n process(es) — reboot keeps them off" 'OK'
}

function Invoke-S5DisableOptionalWindowsFeatures {
    $features = @(
        'Internet-Explorer-Optional-amd64',
        'WorkFolders-Client',
        'Printing-Foundation-Features',
        'FaxServicesClientPackage',
        'MediaPlayback',
        'WindowsMediaPlayer'
    )
    foreach ($f in $features) {
        try {
            Disable-WindowsOptionalFeature -Online -FeatureName $f -NoRestart -ErrorAction SilentlyContinue | Out-Null
            Write-S5Log "Optional feature off: $f" 'OK'
        } catch { }
    }
}
