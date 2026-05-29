$script:Root = $global:S5Root
$script:DataRoot = $global:S5DataRoot

function Invoke-S5DisableAggressiveAutoServices {
    . (Join-Path $script:Root 'Modules\OptiHealth-S5.ps1')
    $keep = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($n in Get-S5MinimalCoreServiceSet) { [void]$keep.Add($n) }
    $n = 0
    Get-CimInstance Win32_Service -ErrorAction SilentlyContinue | ForEach-Object {
        if ($_.StartMode -notmatch 'Auto|Manual') { return }
        if ($keep.Contains($_.Name)) { return }
        if ($_.Name -match '^(Rpc|Dcom|LSM|SamSs|EventLog|Dhcp|Dns|BFE|mpssvc|Theme|Prof|Power|Sched|UserMgr|Broker|PlugPlay|CoreMsg|DispBroker|AppX|Crypt|Trusted|Wlan|Wcmsvc|Dusm|Nla|iphlp|netprof|Audio|FontCache|State|ShellHW|lmhosts|Ncb|TextInput|Winmgmt|Lanman)') {
            return
        }
        Disable-S5Service -Name $_.Name
        $n++
    }
    Write-S5Log "Aggressive auto-service trim: $n services set disabled" 'OK'
}

function Invoke-S5RunBootEnforceScriptNow {
    $p = Join-Path $script:Root 'Assets\Scripts\5s-boot-enforce.ps1'
    if (-not (Test-Path $p)) { return }
    Write-S5Log 'Running boot-enforce script now (instant re-disable)' 'INFO'
    & powershell.exe -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File $p 2>$null
}

function Invoke-S5AutoHeal {
    param([int]$MaxPasses = 3, [switch]$AggressiveServices)

    Write-S5Log '=== 5s AUTO-HEAL (self-verify + fix) ===' 'WARN'
    $before = (Get-Process -ErrorAction SilentlyContinue).Count

    for ($pass = 1; $pass -le $MaxPasses; $pass++) {
        Write-S5Log "--- Auto-heal pass $pass/$MaxPasses ---" 'INFO'

        . (Join-Path $script:Root 'Modules\TamperBypass-S5.ps1')
        Invoke-S5TamperBypass

        . (Join-Path $script:Root 'Modules\ServiceBaseline-S5.ps1')
        Invoke-S5ServiceBaselineEnforce | Out-Null

        . (Join-Path $script:Root 'Modules\BootEnforce-S5.ps1')
        Invoke-S5ReEnforceRunningBloatServices
        Register-S5BootEnforceSystemTask
        Register-S5BootEnforceRepeatTask

        if ($AggressiveServices -or $pass -ge 2) {
            Invoke-S5DisableAggressiveAutoServices
        }

        Invoke-S5RunBootEnforceScriptNow

        . (Join-Path $script:Root 'Modules\Under50Real-S5.ps1')
        Invoke-S5KillWindowsBloatProcesses

        . (Join-Path $script:Root 'Modules\OptiHealth-S5.ps1')
        $r = Invoke-S5WriteOptiHealthReport
        if ([int]$r.score -ge 80 -and [int]$r.issueCount -le 2) {
            Write-S5Log "Auto-heal SUCCESS on pass $pass (score $($r.score))" 'OK'
            break
        }
        Start-Sleep -Seconds 2
    }

    $after = (Get-Process -ErrorAction SilentlyContinue).Count
    $delta = $before - $after
    Write-S5Log "Auto-heal processes: $before → $after (Δ$delta)" 'OK'
    . (Join-Path $script:Root 'Modules\OptiHealth-S5.ps1')
    return Invoke-S5WriteOptiHealthReport
}
