function Invoke-S5SearchKillComplete {
    Write-S5Log '=== Search / Cortana / indexer OFF ===' 'WARN'
    foreach ($svc in @('WSearch', 'SearchIndexer', 'camsvc')) {
        Disable-S5Service -Name $svc
    }
    $searchPolicies = @(
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search'; Name = 'AllowCortana'; Value = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search'; Name = 'AllowSearchToUseLocation'; Value = 0 },
        @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search'; Name = 'DisableWebSearch'; Value = 1 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search'; Name = 'SearchboxTaskbarMode'; Value = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search'; Name = 'BingSearchEnabled'; Value = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search'; Name = 'CortanaConsent'; Value = 0 },
        @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'ShowTaskViewButton'; Value = 0 }
    )
    foreach ($p in $searchPolicies) {
        Set-S5Reg -Path $p.Path -Name $p.Name -Value $p.Value -ErrorAction SilentlyContinue
    }
    foreach ($pat in @('Microsoft.Windows.Search*', 'Microsoft.Search*')) {
        Get-AppxPackage -AllUsers -ErrorAction SilentlyContinue | Where-Object { $_.Name -like $pat } | ForEach-Object {
            try { Remove-AppxPackage -Package $_.PackageFullName -AllUsers -ErrorAction SilentlyContinue } catch { }
        }
    }
    foreach ($n in @('SearchHost', 'SearchIndexer', 'SearchApp', 'SearchProtocolHost', 'SearchFilterHost', 'StartMenuExperienceHost')) {
        Get-Process -Name $n -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    }
    Write-S5Log 'Windows Search disabled — fewer processes + threads' 'OK'
}

function Invoke-S5WebView2RuntimeTrim {
    Write-S5Log '=== WebView2 runtime trim (Brave uses its own engine) ===' 'WARN'
    foreach ($n in @('msedgewebview2', 'msedge', 'MicrosoftEdgeUpdate')) {
        Get-Process -Name $n -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    }
    foreach ($svc in @('edgeupdate', 'edgeupdatem', 'MicrosoftEdgeElevationService', 'EmbeddedBrowserWebView')) {
        Disable-S5Service -Name $svc
    }
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Edge\WebView2' -Name 'InstallWebView2' -Value 0 -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\EdgeUpdate' -Name 'DoNotUpdateToEdgeWithChromium' -Value 1 -ErrorAction SilentlyContinue
    Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object {
        $_.TaskName -match 'Edge|WebView|MicrosoftEdge'
    } | ForEach-Object {
        try { Disable-ScheduledTask -TaskName $_.TaskName -TaskPath $_.TaskPath -ErrorAction SilentlyContinue | Out-Null } catch { }
    }
    Write-S5Log 'WebView2/Edge update trimmed — widgets may be gone (intended)' 'OK'
}

function Invoke-S5MicrosoftStoreRemove {
    Write-S5Log '=== Microsoft Store OFF ===' 'WARN'
    foreach ($svc in @('InstallService', 'WSService', 'ClipSVC', 'AppXSvc')) {
        if ($svc -eq 'AppXSvc') { continue }
        Disable-S5Service -Name $svc -ErrorAction SilentlyContinue
    }
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\WindowsStore' -Name 'RemoveWindowsStore' -Value 1 -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\WindowsStore' -Name 'AutoDownload' -Value 2 -ErrorAction SilentlyContinue
    Get-AppxPackage -AllUsers -ErrorAction SilentlyContinue | Where-Object {
        $_.Name -like 'Microsoft.WindowsStore*' -or $_.Name -like 'Microsoft.StorePurchaseApp*'
    } | ForEach-Object {
        try {
            Remove-AppxPackage -Package $_.PackageFullName -AllUsers -ErrorAction SilentlyContinue
            Write-S5Log "Store Appx removed: $($_.Name)" 'OK'
        } catch { }
    }
    foreach ($n in @('WinStore.App', 'ApplicationFrameHost')) {
        Get-Process -Name $n -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle -match 'Store' } |
            Stop-Process -Force -ErrorAction SilentlyContinue
    }
    Write-S5Log 'Microsoft Store disabled/removed' 'OK'
}

function Invoke-S5DebulkUltra {
    Write-S5Log '=== 5s DEBULK ULTRA (Search, WebView2, Store, WU, Edge) ===' 'WARN'
    Invoke-S5SearchKillComplete
    . (Join-Path $script:Root 'Modules\Edge-S5.ps1')
    Invoke-S5EdgeRemoveComplete
    Invoke-S5WebView2RuntimeTrim
    Invoke-S5MicrosoftStoreRemove
    . (Join-Path $script:Root 'Modules\WindowsUpdate-S5.ps1')
    Invoke-S5WindowsUpdateLock
    Invoke-S5Tweak -TweakId 'disable-background-store-updates' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'brave-switch-pack' -ErrorAction SilentlyContinue | Out-Null
    Write-S5Log 'DEBULK ULTRA complete — reboot for lowest process count' 'WARN'
}
