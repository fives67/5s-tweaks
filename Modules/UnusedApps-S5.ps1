function Test-S5ForceRemovePackage {
    param([string]$PackageName)
    $cfg = Get-S5KeepConfig
    if (-not $cfg.forceRemovePatterns) { return $false }
    foreach ($p in @($cfg.forceRemovePatterns)) {
        if ($PackageName -like $p) { return $true }
    }
    if ($PackageName -match 'Xbox|GamingApp|Microsoft\.Copilot|\.Paint') { return $true }
    return $false
}

function Invoke-S5RemoveUnusedAppx {
    $path = Join-Path $script:DataRoot 'optional-uninstall.json'
    if (-not (Test-Path $path)) { return }
    $doc = Get-Content $path -Raw | ConvertFrom-Json
    $removed = 0

  foreach ($pattern in @($doc.appxPackages)) {
        Get-AppxPackage -AllUsers -ErrorAction SilentlyContinue | Where-Object {
            ($_.Name -like $pattern -or (Test-S5ForceRemovePackage -PackageName $_.Name)) -and
            -not (Test-S5KeepPackage -PackageName $_.Name)
        } | ForEach-Object {
            try {
                Remove-AppxPackage -Package $_.PackageFullName -AllUsers -ErrorAction Stop
                Write-S5Log "Removed: $($_.Name)" 'OK'
                $removed++
            } catch {
                Write-S5Log "Skip: $($_.Name)" 'INFO'
            }
        }
    }
    Write-S5Log "Store cleanup: $removed removed (Copilot, Paint, Xbox, bloat)" 'OK'
}

function Invoke-S5RemoveUnusedPrograms {
    $path = Join-Path $script:DataRoot 'optional-uninstall.json'
    if (-not (Test-Path $path)) { return }
    $doc = Get-Content $path -Raw | ConvertFrom-Json
    $removed = 0

    foreach ($entry in @($doc.programs)) {
        $match = $entry.match
        $apps = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
            'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*' -ErrorAction SilentlyContinue |
            Where-Object { $_.DisplayName -and ($_.DisplayName -like $match) }
        foreach ($app in $apps) {
            $dn = $app.DisplayName
            if (-not (Test-S5SafeToUninstallProgram -DisplayName $dn)) {
                Write-S5Log "Protected: $dn" 'INFO'
                continue
            }
            if ($dn -match 'Steam|GTA|Rockstar|FiveM|NVIDIA|GeForce|AMD|Intel|Discord|Cursor|Brave|Epic Games|Riot') {
                Write-S5Log "Protected game/driver: $dn" 'INFO'
                continue
            }
            $uninstall = $app.UninstallString
            if ([string]::IsNullOrWhiteSpace($uninstall)) { continue }
            Write-S5Log "Uninstalling: $dn" 'WARN'
            if ($uninstall -match 'msiexec') {
                Start-Process 'msiexec.exe' -ArgumentList '/x', $app.PSChildName, '/qn', '/norestart' -Wait -NoNewWindow -ErrorAction SilentlyContinue
            } else {
                Start-Process 'cmd.exe' -ArgumentList '/c', "`"$uninstall`" /quiet /norestart" -Wait -NoNewWindow -ErrorAction SilentlyContinue
            }
            $removed++
        }
    }
    if ($doc.wingetIds) {
        foreach ($id in @($doc.wingetIds)) {
            if (Test-S5KeepPackage -PackageName $id) { continue }
            $p = Start-Process 'winget' -ArgumentList 'uninstall', '--id', $id, '-h', '--accept-source-agreements', '--disable-interactivity' `
                -PassThru -Wait -NoNewWindow -ErrorAction SilentlyContinue
            if ($p -and $p.ExitCode -eq 0) {
                Write-S5Log "Winget removed: $id" 'OK'
                $removed++
            }
        }
    }
    Write-S5Log "Programs: $removed uninstall(s)" 'OK'
}

function Invoke-S5UnusedAppsTrim {
    Write-S5Log '=== 5s Remove bloat apps ===' 'WARN'
    Write-S5Log 'REMOVES: Copilot, Paint, Xbox, Gaming app, Teams, Candy Crush, etc.' 'INFO'
    Write-S5Log 'KEEPS: Desktop, Steam + games, GTA, NVIDIA drivers, Discord, Brave, and your keep list' 'INFO'
    Invoke-S5Tweak -TweakId 'debloat-appx-standard' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5RemoveUnusedAppx
    Invoke-S5RemoveUnusedPrograms
    . (Join-Path $script:Root 'Modules\UserAppsRemove-S5.ps1')
    Invoke-S5UserSelectedAppRemovals
    Write-S5Log 'Bloat removal done' 'OK'
}

function Invoke-S5RealOpti {
    . (Join-Path $script:Root 'Modules\AdaptiveOpti-S5.ps1')
    Invoke-S5AdaptiveFullOpti
}

function Invoke-S5FullDeviceOpti {
    . (Join-Path $script:Root 'Modules\AdaptiveOpti-S5.ps1')
    Invoke-S5AdaptiveFullOptiBase
}
