$script:Root = $global:S5Root

function Remove-S5BrowserCaches {
    $paths = @(
        "$env:LOCALAPPDATA\Google\Chrome",
        "$env:LOCALAPPDATA\Mozilla\Firefox",
        "$env:LOCALAPPDATA\Microsoft\Edge",
        "$env:APPDATA\Opera Software",
        "$env:LOCALAPPDATA\Vivaldi",
        "$env:LOCALAPPDATA\Microsoft\Internet Explorer"
    )
    foreach ($p in $paths) {
        if (-not (Test-Path $p)) { continue }
        try {
            Remove-Item $p -Recurse -Force -ErrorAction Stop
            Write-S5Log "Browser cache removed: $p" 'OK'
        } catch {
            Write-S5Log "Browser cache locked (reboot): $p" 'WARN'
        }
    }
}

function Invoke-S5BrowserBraveOnly {
    Write-S5Log '=== BRAVE ONLY — remove Chrome, Firefox, Edge, IE traces ===' 'WARN'
    . (Join-Path $script:Root 'Modules\Edge-S5.ps1')
    Invoke-S5EdgeAnnihilate

    foreach ($wingetId in @(
        'Google.Chrome', 'Mozilla.Firefox', 'Opera.Opera', 'Opera.OperaGX',
        'Vivaldi.Vivaldi', 'Microsoft.Edge', 'Microsoft.Edge.Stable'
    )) {
        try {
            winget uninstall --id $wingetId --force --accept-source-agreements 2>$null | Out-Null
            Write-S5Log "winget uninstall attempted: $wingetId" 'OK'
        } catch { }
    }

    $uninstallRoots = @(
        "${env:ProgramFiles}\Google\Chrome",
        "${env:ProgramFiles(x86)}\Google\Chrome",
        "${env:ProgramFiles}\Mozilla Firefox",
        "${env:ProgramFiles(x86)}\Mozilla Firefox",
        "${env:ProgramFiles}\Internet Explorer",
        "${env:ProgramFiles(x86)}\Internet Explorer"
    )
    foreach ($p in $uninstallRoots) {
        if (Test-Path $p) {
            try { Remove-Item $p -Recurse -Force -ErrorAction SilentlyContinue } catch { }
        }
    }

    Remove-S5BrowserCaches

    . (Join-Path $script:Root 'Modules\Brave-S5.ps1')
    Invoke-S5BravePrepare | Out-Null
    Invoke-S5SetBraveDefaultBrowser

    foreach ($n in @('chrome', 'firefox', 'iexplore', 'msedge', 'opera', 'vivaldi')) {
        Get-Process -Name $n -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    }

    Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Internet Explorer\Main' -Name 'DisableFirstRunCustomize' -Value 1 -ErrorAction SilentlyContinue
    dism /online /Disable-Feature /FeatureName:Internet-Explorer-Optional-amd64 /Quiet /NoRestart 2>$null | Out-Null

    Write-S5Log 'Brave is your only browser. Reboot to clear leftover processes.' 'OK'
}
