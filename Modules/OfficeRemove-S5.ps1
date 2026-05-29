$script:Root = $global:S5Root
$script:DataRoot = $global:S5DataRoot

function Stop-S5OfficeProcesses {
    $names = @(
        'OUTLOOK', 'olk', 'HxOutlook', 'HxTsr', 'MSOIDS', 'MSOSYNC', 'OfficeClickToRun',
        'OfficeC2RClient', 'OfficeSvc', 'AppVShNotify', 'SDXHelper', 'SDXHelperBgt',
        'WINWORD', 'EXCEL', 'POWERPNT', 'MSACCESS', 'MSPUB', 'ONENOTE', 'lync', 'Teams',
        'msoia', 'protocolhandler', 'OfficeHub', 'Integrator', 'OIS', 'OLicense', 'OSE',
        'OfficeClickToRun', 'AppHost', 'GROOVE', 'POWER', 'VISIO', 'MSOSYNC'
    )
    $killed = 0
    foreach ($n in $names) {
        Get-Process -Name $n -ErrorAction SilentlyContinue | ForEach-Object {
            try {
                Stop-Process -Id $_.Id -Force -ErrorAction Stop
                $killed++
            } catch { }
        }
    }
    Write-S5Log "Office processes stopped: $killed" 'OK'
}

function Disable-S5OfficeServices {
    foreach ($svc in @(
        'ClickToRunSvc', 'OfficeSvc', 'OSPPService', 'OneDrive Updater Service',
        'Microsoft Office Service', 'Microsoft Office Click-to-Run Service'
    )) {
        Disable-S5Service -Name $svc -ErrorAction SilentlyContinue
    }
}

function Remove-S5OfficeAppx {
    $patterns = @(
        'Microsoft.Office.*', 'Microsoft.OutlookForWindows', 'Microsoft.MicrosoftOfficeHub',
        'Microsoft.Office.OneNote', 'Microsoft.Office.Word', 'Microsoft.Office.Excel',
        'Microsoft.Office.PowerPoint', 'Microsoft.Office.Outlook'
    )
    $json = Join-Path $script:DataRoot 'office-appx-remove.json'
    if (Test-Path $json) {
        foreach ($p in @(Get-Content $json -Raw | ConvertFrom-Json)) {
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
        try {
            Remove-AppxPackage -Package $pkg.PackageFullName -AllUsers -ErrorAction Stop
            $n++
            Write-S5Log "Office Appx removed: $($pkg.Name)" 'OK'
        } catch { }
    }
    foreach ($prov in Get-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue) {
        $hit = $false
        foreach ($pat in $patterns) {
            if ($prov.DisplayName -like $pat) { $hit = $true; break }
        }
        if (-not $hit) { continue }
        try {
            Remove-AppxProvisionedPackage -Online -PackageName $prov.PackageName -ErrorAction Stop | Out-Null
            $n++
        } catch { }
    }
    Write-S5Log "Office Appx purge: $n" 'OK'
}

function Uninstall-S5OfficeWin32 {
    $removed = 0
    $guids = @(
        '{90160000-0011-0000-1000-0000000FF1CE}',
        '{90160000-0010-0000-1000-0000000FF1CE}',
        '{90160000-0012-0000-1000-0000000FF1CE}',
        '{90160000-0013-0000-1000-0000000FF1CE}',
        '{90160000-0014-0000-1000-0000000FF1CE}'
    )
    foreach ($g in $guids) {
        $null = Start-Process -FilePath 'msiexec.exe' -ArgumentList "/x $g /qn /norestart" -Wait -NoNewWindow -ErrorAction SilentlyContinue
    }
    Get-Package -ErrorAction SilentlyContinue | Where-Object {
        $_.Name -match 'Microsoft 365|Microsoft Office|Outlook|Office 16|Office 21'
    } | ForEach-Object {
        try {
            Uninstall-Package -Name $_.Name -Force -ErrorAction Stop
            $removed++
            Write-S5Log "Uninstalled package: $($_.Name)" 'OK'
        } catch {
            Write-S5Log "Package skip: $($_.Name) — $_" 'WARN'
        }
    }
    Write-S5Log "Office Win32 uninstall attempts: $removed" 'OK'
}

function Remove-S5OfficeShortcuts {
    $roots = @(
        [Environment]::GetFolderPath('CommonPrograms'),
        [Environment]::GetFolderPath('Programs'),
        "$env:ProgramData\Microsoft\Windows\Start Menu\Programs"
    )
    foreach ($root in $roots) {
        if (-not (Test-Path $root)) { continue }
        foreach ($dir in Get-ChildItem $root -Directory -ErrorAction SilentlyContinue) {
            if ($dir.Name -match 'Office|Outlook|Microsoft Office') {
                try { Remove-Item $dir.FullName -Recurse -Force -ErrorAction Stop } catch { }
            }
        }
        Get-ChildItem $root -Recurse -Filter '*.lnk' -ErrorAction SilentlyContinue | Where-Object {
            $_.Name -match 'Outlook|Word|Excel|PowerPoint|OneNote|Office'
        } | ForEach-Object {
            try { Remove-Item $_.FullName -Force -ErrorAction SilentlyContinue } catch { }
        }
    }
}

function Invoke-S5OfficeAnnihilate {
    Write-S5Log '=== OFFICE / OUTLOOK REMOVAL ===' 'WARN'
    Stop-S5OfficeProcesses
    Disable-S5OfficeServices
    Remove-S5OfficeAppx
    Uninstall-S5OfficeWin32
    Remove-S5OfficeShortcuts
    Invoke-S5Tweak -TweakId 'debloat-kill-processes' -ErrorAction SilentlyContinue | Out-Null
    . (Join-Path $script:Root 'Modules\NativeEngine-S5.ps1')
    Invoke-S5NativeEngineOmega -Passes 8 | Out-Null
    Write-S5Log 'Office removal pass done — reboot recommended' 'WARN'
}
