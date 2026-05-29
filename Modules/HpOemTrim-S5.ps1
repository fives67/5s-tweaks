$script:Root = $global:S5Root

function Test-S5IsHpSystem {
    try {
        $cs = Get-CimInstance Win32_ComputerSystem -ErrorAction Stop
        $m = "$($cs.Manufacturer) $($cs.Model)"
        return $m -match 'HP|Hewlett|OMEN|Victus|Pavilion|EliteDesk|ProDesk'
    } catch { return $false }
}

function Invoke-S5HpOemTrim {
    if (-not (Test-S5IsHpSystem)) {
        Write-S5Log 'HP OEM trim skipped — not an HP system' 'INFO'
        return 0
    }

    Write-S5Log '=== HP OEM TRIM — Omen/Pavilion bloat ===' 'WARN'
    $stopped = 0

    $svcNames = @(
        'HPAppHelperCap', 'HPBTService', 'HPAudioSwitch', 'HP Comm Recover',
        'HPDiagsCap', 'HPPrintScanDoctorService', 'HPSysAssistant', 'HP Touchpoint Analytics Client',
        'HP Touchpoint Manager', 'HPWMISVC', 'SysInfoCap', 'WildTangentHelperService',
        'RtkAudUService', 'SECOMNService', 'OmenCap', 'OMEN Gaming Hub', 'HP Omen Service',
        'HPSystemEventUtility', 'TouchpointAnalyticsClientService', 'HP Sure Run', 'HP Sure Recover',
        'HP Documentation', 'HP Network HSA Service', 'HP Network HSA Service Host'
    )

    foreach ($sn in $svcNames) {
        try {
            $svc = Get-Service -Name $sn -ErrorAction SilentlyContinue
            if (-not $svc) { continue }
            if ($svc.Status -eq 'Running') {
                Stop-Service -Name $sn -Force -ErrorAction SilentlyContinue
                $stopped++
            }
            Set-Service -Name $sn -StartupType Disabled -ErrorAction SilentlyContinue
        } catch { }
    }

    $procNames = @(
        'OmenCommandCenter', 'OmenCap', 'OMEN', 'HPSystemEventUtilityHost', 'HPAudioSwitch',
        'TouchpointAnalyticsClient', 'SysInfoCap', 'HP.HotkeySupport', 'HPJumpStartBridge',
        'HPSupportSolutions', 'HPPrintScanDoctor', 'WildTangent', 'HPCommRecovery',
        'HPEnhancedLighting', 'HPSystemEventUtility'
    )

    foreach ($pn in $procNames) {
        Get-Process -Name $pn -ErrorAction SilentlyContinue | ForEach-Object {
            try {
                Stop-Process -Id $_.Id -Force -ErrorAction Stop
                $stopped++
            } catch { }
        }
    }

    try {
        $tasks = @(
            '\HP\*', '\Hewlett-Packard\*', '\Omen\*'
        )
        foreach ($pat in $tasks) {
            Get-ScheduledTask -TaskPath $pat -ErrorAction SilentlyContinue | ForEach-Object {
                try { Disable-ScheduledTask -TaskName $_.TaskName -TaskPath $_.TaskPath -ErrorAction SilentlyContinue | Out-Null } catch { }
            }
        }
    } catch { }

    Write-S5Log "HP OEM trim: stopped/disabled $stopped services/processes" 'OK'
    return $stopped
}
