$script:Root = $global:S5Root
$script:DataRoot = $global:S5DataRoot

function Test-S5NameIsKept {
    param([string]$Name)
    if (Get-Command Test-S5KeepProcess -ErrorAction SilentlyContinue) {
        return Test-S5KeepProcess -Name $Name
    }
    return $false
}

function Invoke-S5DisableAllBackgroundApps {
    . (Join-Path $script:Root 'Modules\SvchostMega-S5.ps1')
    Invoke-S5DisableBackgroundAppsGlobal

    Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications' -Name 'GlobalUserDisabled' -Value 1 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy' -Name 'LetAppsRunInBackground' -Value 2 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' -Name 'Start_TrackProgs' -Value 0 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' -Name 'SystemPaneSuggestionsEnabled' -Value 0 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' -Name 'SilentInstalledAppsEnabled' -Value 0 -Backup -ErrorAction SilentlyContinue

    $blockPath = Join-Path $script:DataRoot 'background-apps-block.json'
    if (Test-Path $blockPath) {
        $names = @(Get-Content $blockPath -Raw | ConvertFrom-Json)
        $root = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications'
        foreach ($n in $names) {
            if (Test-S5NameIsKept -Name $n) { continue }
            $p = Join-Path $root $n
            if (-not (Test-Path $p)) { New-Item -Path $p -Force | Out-Null }
            Set-ItemProperty -Path $p -Name 'Disabled' -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $p -Name 'DisabledByUser' -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
        }
        Write-S5Log "5s: blocked background for $($names.Count) app entries (keep-list skipped)" 'OK'
    }

    
    Get-AppxPackage -ErrorAction SilentlyContinue | ForEach-Object {
        $fn = $_.PackageFamilyName
        $short = ($_.Name -split '\.')[-1]
        if (Test-S5NameIsKept -Name $short) { return }
        if (Test-S5NameIsKept -Name $short) { return }
        try {
            $key = "HKCU:\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications\$fn"
            if (-not (Test-Path $key)) { New-Item -Path $key -Force | Out-Null }
            Set-ItemProperty -Path $key -Name 'Disabled' -Value 1 -Force -ErrorAction SilentlyContinue
        } catch { }
    }
}

function Invoke-S5StartupNuke {
    . (Join-Path $script:Root 'Modules\ProcessTrim-S5.ps1')
    Invoke-S5StartupTrim

    $run = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
    $extraPath = Join-Path $script:DataRoot 'startup-run-bloat.json'
    $extra = if (Test-Path $extraPath) { @(Get-Content $extraPath -Raw | ConvertFrom-Json) } else { @() }

    if (Test-Path $run) {
        $props = Get-ItemProperty -Path $run -ErrorAction SilentlyContinue
        if ($props) {
            $props.PSObject.Properties | Where-Object {
                $_.Name -notin @('PSPath', 'PSParentPath', 'PSChildName', 'PSDrive', 'PSProvider')
            } | ForEach-Object {
                $n = $_.Name
                if (Test-S5NameIsKept -Name $n) { return }
                $remove = $false
                foreach ($e in $extra) { if ($n -like "$e*") { $remove = $true; break } }
                if ($n -match 'Edge|MicrosoftEdge') { $remove = $true }
                if ($remove) {
                    Remove-ItemProperty -Path $run -Name $n -Force -ErrorAction SilentlyContinue
                    Write-S5Log "Startup removed: $n" 'OK'
                }
            }
        }
    }

    $runOnce = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\RunOnce'
    if (Test-Path $runOnce) {
        Get-ItemProperty -Path $runOnce -ErrorAction SilentlyContinue | Out-Null
    }
}

function Invoke-S5KillAllBackgroundBloat {
    $listPath = Join-Path $script:DataRoot 'bloat-processes.json'
    $extPath = Join-Path $script:DataRoot 'bloat-processes-extended.json'
    $ultraPath = Join-Path $script:DataRoot 'bloat-processes-ultra100.json'
    $elitePath = Join-Path $script:DataRoot 'bloat-processes-elite55.json'
    $targets = @()
    if (Test-Path $listPath) { $targets += @(Get-Content $listPath -Raw | ConvertFrom-Json) }
    if (Test-Path $extPath) { $targets += @(Get-Content $extPath -Raw | ConvertFrom-Json) }
    if (Test-Path $ultraPath) { $targets += @(Get-Content $ultraPath -Raw | ConvertFrom-Json) }
    if (Test-Path $elitePath) { $targets += @(Get-Content $elitePath -Raw | ConvertFrom-Json) }
    $targets = $targets | Select-Object -Unique

    $killed = 0
    foreach ($name in $targets) {
        if (Test-S5NameIsKept -Name $name) { continue }
        Get-Process -Name $name -ErrorAction SilentlyContinue | ForEach-Object {
            try {
                Stop-Process -Id $_.Id -Force -ErrorAction Stop
                $killed++
            } catch { }
        }
    }

    Get-Process | Where-Object {
        $_.ProcessName -notmatch '^(csrss|wininit|services|lsass|svchost|System|Registry|smss|dwm|explorer)$'
    } | ForEach-Object {
        $pn = $_.ProcessName
        if (Test-S5NameIsKept -Name $pn) { return }
        if ($pn -match '^(RuntimeBroker|dllhost|conhost|sihost|taskhostw|fontdrvhost)$') { return }
        foreach ($t in $targets) {
            if ($pn -like "$t*") {
                try { Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue; $killed++ } catch { }
                break
            }
        }
    }

    Write-S5Log "5s background kill: stopped $killed bloat process(es) — Discord/Cursor/Brave kept" 'OK'
}

function Invoke-S5BackgroundNuke {
    Write-S5Log '=== 5s BACKGROUND NUKE — all unneeded background off ===' 'WARN'
    Invoke-S5DisableAllBackgroundApps
    Invoke-S5StartupNuke
    Invoke-S5KillAllBackgroundBloat
    . (Join-Path $script:Root 'Modules\ScheduledTasks-S5.ps1')
    Invoke-S5DisableBloatScheduledTasks | Out-Null
    Invoke-S5Tweak -TweakId 'debloat-kill-processes' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'disable-widgets-feed' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'disable-xbox-background' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'storage-sense-off' -ErrorAction SilentlyContinue | Out-Null
    Write-S5Log 'Background nuke done — reboot. Apps you OPEN still work; they just wont sit in background.' 'WARN'
}
