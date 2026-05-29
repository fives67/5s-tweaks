$script:DataRoot = $global:S5DataRoot
$script:Root = $global:S5Root

function Remove-S5MicrosoftStartMenuShortcuts {
    $roots = @(
        [Environment]::GetFolderPath('CommonPrograms'),
        [Environment]::GetFolderPath('Programs')
    )
    $removed = 0
    foreach ($root in $roots) {
        if (-not (Test-Path $root)) { continue }
        foreach ($dir in Get-ChildItem $root -Directory -ErrorAction SilentlyContinue) {
            if ($dir.Name -match '^(Microsoft|Xbox|Windows|Office|OneDrive|Copilot|Teams|Skype|Zune|Windows Kits)') {
                try {
                    Remove-Item $dir.FullName -Recurse -Force -ErrorAction Stop
                    $removed++
                    Write-S5Log "Removed Start Menu folder: $($dir.FullName)" 'OK'
                } catch {
                    Write-S5Log "Start Menu folder skip: $($dir.Name) — $_" 'WARN'
                }
            }
        }
        foreach ($lnk in Get-ChildItem $root -File -Filter '*.lnk' -ErrorAction SilentlyContinue) {
            if ($lnk.Name -match 'Microsoft|Store|Xbox|Copilot|Teams|Edge|OneDrive|Outlook|Office|Word|Excel|PowerPoint|Get Help|Feedback|Solitaire|Clipchamp|Paint|Mail|Calendar|Maps|News|Weather|Your Phone|Phone Link|Mixed Reality|Skype|To Do|Whiteboard|Power Automate|Family|Dev Home') {
                try {
                    Remove-Item $lnk.FullName -Force -ErrorAction Stop
                    $removed++
                } catch { }
            }
        }
    }
    $pd = Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs'
    if (Test-Path $pd) {
        foreach ($sub in @('Microsoft Edge', 'Microsoft Tools', 'Windows Accessories', 'Xbox', 'Accessibility')) {
            $p = Join-Path $pd $sub
            if (Test-Path $p) {
                try { Remove-Item $p -Recurse -Force -ErrorAction SilentlyContinue; $removed++ } catch { }
            }
        }
    }
    Write-S5Log "Start Menu Microsoft links removed: $removed" 'OK'
}

function Remove-S5MicrosoftAppxBulk {
    $patterns = @(
        'Microsoft.WindowsStore', 'Microsoft.StorePurchaseApp', 'Microsoft.Xbox*',
        'Microsoft.GamingApp', 'Microsoft.XboxGame*', 'Microsoft.XboxSpeech*',
        'Microsoft.Copilot', 'Microsoft.Bing*', 'Microsoft.GetHelp', 'Microsoft.Getstarted',
        'Microsoft.MicrosoftSolitaireCollection',
        'Microsoft.Clipchamp', 'Microsoft.Todos', 'Microsoft.People', 'Microsoft.SkypeApp',
        'Microsoft.YourPhone', 'Microsoft.Paint', 'Microsoft.WindowsFeedbackHub',
        'Microsoft.Zune*', 'Microsoft.MixedReality*', 'Microsoft.Windows.DevHome',
        'Microsoft.Windows.ParentalControls', 'Microsoft.WindowsAlarms', 'Microsoft.WindowsCamera',
        'Microsoft.WindowsMaps', 'Microsoft.WindowsSoundRecorder', 'Microsoft.WindowsTerminal',
        'MicrosoftCorporationII.MicrosoftFamily', 'MicrosoftTeams',
        'Microsoft.PowerAutomateDesktop', 'Microsoft.MicrosoftStickyNotes', 'Microsoft.ScreenSketch',
        'Microsoft.Windows.Photos', 'Microsoft.WindowsCalculator', 'Microsoft.WindowsCommunicationsApps',
        'Microsoft.Windows.SecHealthUI', 'Microsoft.Widgets', 'Microsoft.StartExperiencesApp'
    )
    $jsonPath = Join-Path $script:DataRoot 'appx-microsoft-remove.json'
    if (Test-Path $jsonPath) {
        foreach ($p in @(Get-Content $jsonPath -Raw | ConvertFrom-Json)) {
            if ($p) { $patterns += [string]$p }
        }
    }
    $n = 0
    foreach ($pkg in Get-AppxPackage -AllUsers -ErrorAction SilentlyContinue) {
        $hit = $false
        foreach ($pat in $patterns) {
            if ($pkg.Name -like $pat) { $hit = $true; break }
        }
        if (-not $hit) { continue }
        if (Test-S5KeepPackage -PackageName $pkg.Name) { continue }
        try {
            Remove-AppxPackage -Package $pkg.PackageFullName -AllUsers -ErrorAction Stop
            $n++
            Write-S5Log "Appx removed: $($pkg.Name)" 'OK'
        } catch {
            try { Remove-AppxPackage -Package $pkg.PackageFullName -ErrorAction SilentlyContinue; $n++ } catch { }
        }
    }
  foreach ($prov in Get-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue) {
        $hit = $false
        foreach ($pat in $patterns) {
            if ($prov.DisplayName -like $pat) { $hit = $true; break }
        }
        if (-not $hit) { continue }
        if (Test-S5KeepPackage -PackageName $prov.DisplayName) { continue }
        try {
            Remove-AppxProvisionedPackage -Online -PackageName $prov.PackageName -ErrorAction Stop | Out-Null
            $n++
            Write-S5Log "Provisioned removed: $($prov.DisplayName)" 'OK'
        } catch { }
    }
    Write-S5Log "Microsoft Appx purge: $n packages" 'OK'
}

function Invoke-S5MicrosoftPurge {
    Write-S5Log '=== MICROSOFT PURGE (real — Start Menu + Store + Appx) ===' 'WARN'
    . (Join-Path $script:Root 'Modules\StartMenuAnnihilator-S5.ps1')
    Invoke-S5StartMenuAnnihilator
    Remove-S5MicrosoftStartMenuShortcuts
    Remove-S5MicrosoftAppxBulk
    . (Join-Path $script:Root 'Modules\DebulkUltra-S5.ps1')
    Invoke-S5MicrosoftStoreRemove
    Invoke-S5SearchKillComplete
    Invoke-S5WebView2RuntimeTrim
    foreach ($n in @('WinStore.App', 'StartMenuExperienceHost', 'SearchHost', 'WidgetService', 'ShellExperienceHost')) {
        Get-Process -Name $n -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    }
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent' -Name 'DisableWindowsConsumerFeatures' -Value 1 -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\WindowsStore' -Name 'RemoveWindowsStore' -Value 1 -ErrorAction SilentlyContinue
    Write-S5Log 'Microsoft purge done — REBOOT. Store shortcuts gone; re-run if Windows Update restores tiles' 'WARN'
}
