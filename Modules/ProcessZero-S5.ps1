function Invoke-S5ProcessZero {
    Write-S5Log '=== 5s ZERO process trim (apex) ===' 'WARN'

    . (Join-Path $script:Root 'Modules\ProcessAscend-S5.ps1')
    Invoke-S5ProcessAscend

    $zeroSvc = Join-Path $script:DataRoot 'services-elite-zero.json'
    if (Test-Path $zeroSvc) {
        $names = @(Get-Content $zeroSvc -Raw | ConvertFrom-Json)
        if ($names.Count -gt 0) {
            Invoke-S5DisableServicesFromList -Names $names
            Write-S5Log "ZERO services: $($names.Count)" 'OK'
        }
    }

    foreach ($id in @(
        'process-nuclear-idle-pack',
        'process-extreme-idle-pack',
        'process-ultra-55-pack',
        '5s-shell-nuke-pack',
        'services-ultra-trim-pack'
    )) {
        Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
    }

    $bloat = @(
        'OneDrive', 'OneDriveStandaloneUpdater', 'Microsoft.SharePoint',
        'SearchApp', 'SearchIndexer', 'WidgetService', 'YourPhoneAppProxy',
        'GameBarPresenceWriter', 'Video.UI'
    )
    foreach ($n in $bloat) {
        Get-Process -Name $n -ErrorAction SilentlyContinue | ForEach-Object {
            try { Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue } catch { }
        }
    }

    Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications' -Name 'GlobalUserDisabled' -Value 1 -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search' -Name 'BackgroundAppGlobalToggle' -Value 0 -ErrorAction SilentlyContinue

    Write-S5Log 'ZERO complete — REBOOT NOW · idle target ~18–35' 'WARN'
}
