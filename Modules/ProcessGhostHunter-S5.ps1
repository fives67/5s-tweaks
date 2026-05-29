$script:DataRoot = $global:S5DataRoot

function Get-S5CoreProcessWhitelist {
    @(
        'System', 'Registry', 'smss', 'csrss', 'wininit', 'services', 'lsass', 'svchost',
        'dwm', 'explorer', 'fontdrvhost', 'sihost', 'taskhostw', 'ctfmon', 'conhost',
        'WmiPrvSE', 'spoolsv', 'audiodg', 'Idle', 'Memory Compression', 'Secure System',
        'Registry', 'winlogon', 'LogonUI', 'RuntimeBroker'
    )
}

function Test-S5ProcessIsBloatByName {
    param([string]$Name)
    if ([string]::IsNullOrWhiteSpace($Name)) { return $false }
    $patterns = @(
        'MsMpEng', 'NisSrv', 'SecurityHealth', 'Defender', 'MpCmdRun', 'smartscreen',
        'SearchHost', 'SearchIndexer', 'SearchApp', 'SearchProtocol', 'SearchFilter',
        'Widget', 'GameBar', 'Xbox', 'Copilot', 'YourPhone', 'PhoneExperience',
        'OneDrive', 'MicrosoftEdge', 'msedge', 'msedgewebview', 'EdgeUpdate',
        'StartMenuExperience', 'ShellExperience', 'CrossDevice', 'WebView',
        'Clipchamp', 'Teams', 'Skype', 'Cortana', 'MixedReality', 'Solitaire',
        'Feedback', 'GetHelp', 'OfficeHub', 'SharePoint', 'WidgetsPlatform',
        'AdobeUpdate', 'CCXProcess', 'AcroTray', 'iTunesHelper', 'Spotify',
        'EpicWebHelper', 'OriginWebHelper', 'SteamService', 'steamservice'
    )
    foreach ($p in $patterns) {
        if ($Name -like "*$p*") { return $true }
    }
    $json = Join-Path $script:DataRoot 'process-kill-patterns.json'
    if (Test-Path $json) {
        foreach ($p in @(Get-Content $json -Raw | ConvertFrom-Json)) {
            if ($Name -like "*$p*") { return $true }
        }
    }
    return $false
}

function Test-S5ProcessPathIsOrphan {
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return $false }
    if (-not (Test-Path -LiteralPath $Path)) { return $true }
    if ($Path -match '\\Windows\.old\\|\\$Recycle\.Bin\\|\\Deleted\\|\\Uninstall\\') { return $true }
    if ($Path -match '\\Microsoft\\Edge\\|\\EdgeUpdate\\|\\WindowsApps\\.*Microsoft\.(Store|Xbox|Copilot|Teams)') { return $true }
    return $false
}

function Invoke-S5GhostProcessHunter {
    Write-S5Log '=== Ghost process hunter (deleted apps + Defender + bloat) ===' 'WARN'
    $whitelist = Get-S5CoreProcessWhitelist
    $killed = 0
    $listed = 0

    foreach ($p in Get-Process -ErrorAction SilentlyContinue) {
        $name = $p.ProcessName
        if ($whitelist -contains $name) { continue }
        if (Get-Command Test-S5KeepProcess -ErrorAction SilentlyContinue) {
            if (Test-S5KeepProcess -Name $name) { continue }
        }

        $shouldKill = Test-S5ProcessIsBloatByName -Name $name
        $path = $null
        try { $path = $p.MainModule.FileName } catch { }

        if (-not $shouldKill -and $path) {
            $shouldKill = Test-S5ProcessPathIsOrphan -Path $path
        }

        if (-not $shouldKill) { continue }

        try {
            Stop-Process -Id $p.Id -Force -ErrorAction Stop
            $killed++
            if ($listed -lt 25) {
                Write-S5Log "Killed: $name $(if ($path) { "($path)" } else { '' })" 'OK'
                $listed++
            }
        } catch { }
    }

    if ($listed -ge 25) { Write-S5Log '… additional processes killed (not all logged)' 'INFO' }

  
    Get-Process -Name 'ApplicationFrameHost', 'RuntimeBroker' -ErrorAction SilentlyContinue | ForEach-Object {
        try {
            $title = $_.MainWindowTitle
            if ($title -match 'Store|Xbox|Copilot|Teams|Widget|Get Help|Feedback') {
                Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue
                $killed++
            }
        } catch { }
    }

    Write-S5Log "Ghost hunter: $killed processes stopped" 'OK'
    return $killed
}
