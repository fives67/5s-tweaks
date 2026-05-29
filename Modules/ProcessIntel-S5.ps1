$script:Root = $global:S5Root
$script:DataRoot = $global:S5DataRoot

function Get-S5ProcessKeepNames {
    $keep = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    $path = Join-Path $script:DataRoot 'apps-keep-list.json'
    if (Test-Path $path) {
        try {
            $j = Get-Content $path -Raw | ConvertFrom-Json
            foreach ($n in @($j.processNames)) { if ($n) { [void]$keep.Add([string]$n) } }
        } catch { }
    }
    foreach ($n in @('5sTweaks', 'powershell', 'pwsh', 'cmd', 'WmiPrvSE')) { [void]$keep.Add($n) }
    @($keep)
}

function Get-S5ProcessBloatDatabase {
    $path = Join-Path $script:DataRoot 'process-bloat-database.json'
    if (-not (Test-Path $path)) { return @{ bloat = @(); review = @(); windowsCore = @() } }
    $j = Get-Content $path -Raw | ConvertFrom-Json
    @{
        bloat = @($j.bloat)
        review = @($j.review)
        windowsCore = @($j.windowsCore)
    }
}

function Test-S5ProcessNameInKeep {
    param([string]$Name, [string[]]$Keep)
    foreach ($k in $Keep) {
        if ($Name -like "*$k*") { return $true }
    }
    $false
}

function Get-S5ProcessIntelCategory {
    param([string]$Name, $Db, [string[]]$Keep)
    if (Test-S5ProcessNameInKeep -Name $Name -Keep $Keep) { return 'Keep' }
    foreach ($c in $Db.windowsCore) { if ($Name -ieq $c) { return 'Windows core' } }
    foreach ($b in $Db.bloat) { if ($Name -ieq $b -or $Name -like "$b*") { return 'Bloat' } }
    foreach ($r in $Db.review) { if ($Name -ieq $r) { return 'Review' } }
    if ($Name -match '^(svchost|dllhost|conhost)$') { return 'Windows core' }
    'Unknown'
}

function Invoke-S5ProcessIntelAudit {
    $keep = Get-S5ProcessKeepNames
    $db = Get-S5ProcessBloatDatabase
    $rows = [System.Collections.Generic.List[object]]::new()
    $bloatCount = 0
    $keepCount = 0

    foreach ($p in Get-Process -ErrorAction SilentlyContinue) {
        $name = $p.ProcessName
        $cat = Get-S5ProcessIntelCategory -Name $name -Db $db -Keep $keep
        $mb = 0
        try { $mb = [math]::Round($p.WorkingSet64 / 1MB, 1) } catch { }
        if ($cat -eq 'Bloat') { $bloatCount++ }
        if ($cat -eq 'Keep') { $keepCount++ }
        $rows.Add([ordered]@{
            name = $name
            pid = $p.Id
            category = $cat
            ramMb = $mb
            canKill = ($cat -eq 'Bloat')
        })
    }

    $report = @{
        utc = (Get-Date).ToUniversalTime().ToString('o')
        total = $rows.Count
        bloatRunning = $bloatCount
        keepRunning = $keepCount
        processes = @($rows | Sort-Object { switch ($_.category) { 'Bloat' { 0 } 'Review' { 1 } 'Unknown' { 2 } default { 3 } } }, name)
    }
    $cfg = Join-Path $script:Root 'Config'
    if (-not (Test-Path $cfg)) { New-Item -ItemType Directory -Path $cfg -Force | Out-Null }
    $out = Join-Path $cfg 'process-intel-report.json'
    $report | ConvertTo-Json -Depth 6 | Set-Content $out -Encoding UTF8
    Write-S5Log "Process INTEL audit: $($rows.Count) running | $bloatCount bloat | $keepCount protected" 'OK'
    return $report
}

function Invoke-S5DisableBloatStartupEntries {
    $db = Get-S5ProcessBloatDatabase
    $keep = Get-S5ProcessKeepNames
    $n = 0
    $paths = @(
        'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run',
        'HKLM:\Software\Microsoft\Windows\CurrentVersion\Run',
        'HKCU:\Software\Microsoft\Windows\CurrentVersion\RunOnce',
        'HKLM:\Software\Microsoft\Windows\CurrentVersion\RunOnce'
    )
    foreach ($regPath in $paths) {
        if (-not (Test-Path $regPath)) { continue }
        Get-ItemProperty -Path $regPath -ErrorAction SilentlyContinue | ForEach-Object {
            $_.PSObject.Properties | ForEach-Object {
                if ($_.Name -match '^PS') { return }
                $val = [string]$_.Value
                foreach ($b in $db.bloat) {
                    if ($val -like "*$b*" -or $_.Name -like "*$b*") {
                        if (Test-S5ProcessNameInKeep -Name $b -Keep $keep) { return }
                        Remove-ItemProperty -Path $regPath -Name $_.Name -Force -ErrorAction SilentlyContinue
                        $n++
                        break
                    }
                }
            }
        }
    }
    Write-S5Log "Startup entries removed for bloat apps: $n" 'OK'
}

function Invoke-S5ProcessIntelKill {
    $keep = Get-S5ProcessKeepNames
    $db = Get-S5ProcessBloatDatabase
    $killed = 0
    foreach ($p in Get-Process -ErrorAction SilentlyContinue) {
        $name = $p.ProcessName
        $cat = Get-S5ProcessIntelCategory -Name $name -Db $db -Keep $keep
        if ($cat -ne 'Bloat') { continue }
        if ($name -match '^(RuntimeBroker|explorer|svchost|csrss|winlogon|dwm|lsass|services)$') { continue }
        try {
            Stop-Process -Id $p.Id -Force -ErrorAction Stop
            $killed++
        } catch { }
    }
    Write-S5Log "Process INTEL killed $killed bloat processes now" 'OK'
    return $killed
}

function Invoke-S5ProcessOmniscientTrim {
    Write-S5Log '=== 5s OMNISCIENT PROCESS TRIM ===' 'WARN'
    $before = (Get-Process -ErrorAction SilentlyContinue).Count

    Invoke-S5ProcessIntelAudit | Out-Null
    Invoke-S5ProcessIntelKill | Out-Null

    . (Join-Path $script:Root 'Modules\ProcessRealOpti-S5.ps1')
    Invoke-S5ProcessRealOpti

    . (Join-Path $script:Root 'Modules\Under50Real-S5.ps1')
    Invoke-S5KillWindowsBloatProcesses

    . (Join-Path $script:Root 'Modules\ProcessGhostHunter-S5.ps1')
    Invoke-S5GhostProcessHunter -ErrorAction SilentlyContinue

    . (Join-Path $script:Root 'Modules\ProcessNullTrim-S5.ps1')
    Invoke-S5ProcessNullTrim -ErrorAction SilentlyContinue

    foreach ($id in @('5s-svchost-omega-pack', '5s-background-nuke-pack', 'debloat-kill-processes')) {
        Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
    }

    $after = (Get-Process -ErrorAction SilentlyContinue).Count
    Write-S5Log "OMNISCIENT: processes $before -> $after (reboot for permanent low)" 'OK'
}
