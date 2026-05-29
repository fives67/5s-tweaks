$script:Root = $global:S5Root

function Get-S5MinimalCoreServiceSet {
    @(
        'RpcSs', 'DcomLaunch', 'LSM', 'SamSs', 'EventLog', 'Dhcp', 'Dnscache', 'BFE', 'mpssvc',
        'Themes', 'ProfSvc', 'Power', 'Schedule', 'UserManager', 'Audiosrv', 'AudioSrv',
        'WlanSvc', 'Wcmsvc', 'DusmSvc', 'NlaSvc', 'iphlpsvc', 'netprofm', 'PlugPlay',
        'BrokerInfrastructure', 'DsmSvc', 'AppXSvc', 'CryptSvc', 'TrustedInstaller',
        'FontCache', 'StateRepository', 'CoreMessagingRegistrar', 'SystemEventsBroker',
        'DispBrokerDesktopSvc', 'LanmanWorkstation', 'NSI', 'ShellHWDetection', 'lmhosts',
        'NcbService', 'TextInputManagementService', 'cbdhsvc', 'Winmgmt', 'LanmanServer'
    )
}

function Test-S5BootEnforceTaskRegistered {
    $t = Get-ScheduledTask -TaskName '5sTweaksBootEnforceSystem' -ErrorAction SilentlyContinue
    return ($null -ne $t -and $t.State -ne 'Disabled')
}

function Invoke-S5WriteOptiHealthReport {
  param([int]$ProcessTarget = 45)
    $issues = [System.Collections.Generic.List[string]]::new()
    $passed = [System.Collections.Generic.List[string]]::new()
    $procCount = (Get-Process -ErrorAction SilentlyContinue).Count

    $badProcs = @('MsMpEng', 'NisSrv', 'msedge', 'MicrosoftEdgeUpdate', 'SearchHost', 'SearchIndexer', 'WidgetService', 'SecurityHealthSystray')
    foreach ($n in $badProcs) {
        if (Get-Process -Name $n -ErrorAction SilentlyContinue) {
            $issues.Add("Process running: $n")
        } else {
            $passed.Add("Process clear: $n")
        }
    }

    $badSvcs = @('WinDefend', 'WdNisSvc', 'SysMain', 'DiagTrack', 'WSearch', 'edgeupdate', 'Sense')
    foreach ($s in $badSvcs) {
        $svc = Get-Service -Name $s -ErrorAction SilentlyContinue
        if ($svc -and $svc.Status -eq 'Running') {
            $issues.Add("Service running: $s")
        } elseif ($svc) {
            $passed.Add("Service stopped: $s")
        }
    }

    if (Test-S5BootEnforceTaskRegistered) {
        $passed.Add('Boot enforce SYSTEM task active')
    } else {
        $issues.Add('Boot enforce task missing — run FULL OPTI as Admin')
    }

    $score = 100
    $score -= [Math]::Min(40, $issues.Count * 8)
    if ($procCount -gt $ProcessTarget + 40) { $score -= 15 }
    elseif ($procCount -gt $ProcessTarget + 15) { $score -= 8 }
    elseif ($procCount -le $ProcessTarget) { $passed.Add("Process target met: $procCount") }
    if ($score -lt 0) { $score = 0 }

    $grade = if ($score -ge 90) { 'MAXED' }
        elseif ($score -ge 75) { 'STRONG' }
        elseif ($score -ge 55) { 'PARTIAL' }
        else { 'NEEDS OPTI' }

    $cfg = Join-Path $script:Root 'Config'
    if (-not (Test-Path $cfg)) { New-Item -ItemType Directory -Path $cfg -Force | Out-Null }
    $report = @{
        score = $score
        grade = $grade
        processCount = $procCount
        targetIdle = $ProcessTarget
        issueCount = $issues.Count
        issues = @($issues)
        passed = @($passed | Select-Object -First 12)
        bootTaskOk = (Test-S5BootEnforceTaskRegistered)
        hostname = $env:COMPUTERNAME
        utc = (Get-Date).ToUniversalTime().ToString('o')
        autoVerified = $true
    }
    $path = Join-Path $cfg 'opti-health.json'
    $report | ConvertTo-Json -Depth 5 | Set-Content -Path $path -Encoding UTF8
    Write-S5Log "OPTIMIZATION HEALTH: $grade ($score/100) · $procCount processes · $($issues.Count) issues" $(if ($score -ge 75) { 'OK' } else { 'WARN' })
    if ($issues.Count -gt 0) {
        Write-S5Log "Issues: $($issues -join ' | ')" 'WARN'
    }
    return $report
}
