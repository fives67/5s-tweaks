$script:Root = $global:S5Root
$script:DataRoot = $global:S5DataRoot

function Invoke-S5StartupTrim {
    $run = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
    $keep = @()
    $keepPath = Join-Path $script:DataRoot 'apps-keep-list.json'
    if (Test-Path $keepPath) {
        $j = Get-Content $keepPath -Raw | ConvertFrom-Json
        $keep = @($j.startupRunKeys) + @($j.processNames)
    }
    $optional = @(
        'OneDrive', 'Spotify', 'EpicGamesLauncher', 'Steam',
        'MicrosoftTeams', 'Teams', 'Zoom', 'Skype', 'iTunesHelper', 'AdobeAAMUpdater-1.0'
    )
    foreach ($name in $optional) {
        $skip = $false
        foreach ($k in $keep) { if ($name -like "$k*") { $skip = $true; break } }
        if ($skip) { continue }
        if (Get-ItemProperty -Path $run -Name $name -ErrorAction SilentlyContinue) {
            Remove-ItemProperty -Path $run -Name $name -ErrorAction SilentlyContinue
            Write-S5Log "Startup: removed $name from Run (open app manually when needed)"
        }
    }
}

function Invoke-S5OptionalServicesTrim {
    param([switch]$Aggressive)
    $extra = @(
        'Fax', 'MapsBroker', 'RetailDemo', 'WMPNetworkSvc', 'SharedAccess',
        'TabletInputService', 'WbioSrvc', 'WpcMonSvc', 'CscService'
    )
    if ($Aggressive) {
        $extra += @('WSearch', 'Spooler', 'PrintNotify')
    }
    foreach ($s in $extra) {
        Disable-S5Service -Name $s
    }
}

function Invoke-S5KillOptionalBackground {
    $names = @(
        'OneDrive', 'Spotify', 'EpicGamesLauncher', 'SearchHost', 'WidgetService',
        'PhoneExperienceHost', 'YourPhoneAppProxy', 'GameBarPresenceWriter'
    )
    
    foreach ($n in $names) {
        Get-Process -Name $n -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    }
    Write-S5Log 'Stopped optional background apps (they may return until startup entries removed)'
}
