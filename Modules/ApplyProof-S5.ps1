$script:Root = $global:S5Root
$script:DataRoot = $global:S5DataRoot

function Test-S5ScheduledTaskExists {
    param([string]$Name)
    try {
        $t = Get-ScheduledTask -TaskName $Name -ErrorAction Stop
        return ($null -ne $t)
    } catch { return $false }
}

function Invoke-S5ApplyProof {
    param(
        [string[]]$AppliedIds = @(),
        [int]$ProcessBefore = 0
    )
    Write-S5Log '=== APPLY PROOF — locking in tweaks now ===' 'WARN'

    $before = if ($ProcessBefore -gt 0) { $ProcessBefore } else { (Get-Process -ErrorAction SilentlyContinue).Count }

    . (Join-Path $script:Root 'Modules\BootEnforce-S5.ps1')
    try {
        . (Join-Path $script:Root 'Modules\ServiceBaseline-S5.ps1')
        Invoke-S5ServiceBaselineEnforce -ErrorAction SilentlyContinue
    } catch { Write-S5Log "Apply proof baseline: $_" 'WARN' }

    try {
        Invoke-S5ReEnforceRunningBloatServices
    } catch { Write-S5Log "Apply proof services: $_" 'WARN' }

    try {
        . (Join-Path $script:Root 'Modules\Under50Real-S5.ps1')
        Invoke-S5KillWindowsBloatProcesses
    } catch { Write-S5Log "Apply proof kill: $_" 'WARN' }

    try {
        . (Join-Path $script:Root 'Modules\ProcessOmega-S5.ps1')
        Invoke-S5ProcessOmegaTrim | Out-Null
    } catch {
        try {
            . (Join-Path $script:Root 'Modules\ProcessIntel-S5.ps1')
            $intelKilled = Invoke-S5ProcessIntelKill
            if ($intelKilled -gt 0) { Write-S5Log "Apply proof INTEL: $intelKilled bloat processes ended" 'OK' }
        } catch { Write-S5Log "Apply proof INTEL: $_" 'WARN' }
    }

    try {
        . (Join-Path $script:Root 'Modules\TamperBypass-S5.ps1')
        Invoke-S5TamperBypass -ErrorAction SilentlyContinue
    } catch { }

    try {
        . (Join-Path $script:Root 'Modules\AutoHeal-S5.ps1')
        Invoke-S5AutoHeal -MaxPasses 2 -AggressiveServices
    } catch { Write-S5Log "Apply proof auto-heal: $_" 'WARN' }

    try {
        . (Join-Path $script:Root 'Modules\OptiHealth-S5.ps1')
        Invoke-S5WriteOptiHealthReport
    } catch { }

    $after = (Get-Process -ErrorAction SilentlyContinue).Count
    $bootOk = (Test-S5ScheduledTaskExists '5sTweaksBootEnforceSystem')
    $repeatOk = (Test-S5ScheduledTaskExists '5sTweaksBootEnforceRepeat')
    $guardOk = (Test-S5ScheduledTaskExists '5sTweaksBloatGuard')
    $sentinelOk = (Test-S5ScheduledTaskExists '5sTweaksProcessSentinel')

    $healthScore = 0
    $healthPath = Join-Path $script:Root 'Config\opti-health.json'
    if (Test-Path $healthPath) {
        try {
            $h = Get-Content $healthPath -Raw | ConvertFrom-Json
            if ($h.score) { $healthScore = [int]$h.score }
            elseif ($h.healthScore) { $healthScore = [int]$h.healthScore }
        } catch { }
    }

    $cfg = Join-Path $script:Root 'Config'
    if (-not (Test-Path $cfg)) { New-Item -ItemType Directory -Path $cfg -Force | Out-Null }

    $proof = @{
        utc = (Get-Date).ToUniversalTime().ToString('o')
        processBefore = $before
        processAfter = $after
        processDelta = ($before - $after)
        healthScore = $healthScore
        bootEnforceTask = $bootOk
        bootRepeatTask = $repeatOk
        bloatGuardTask = $guardOk
        processSentinelTask = $sentinelOk
        appliedCount = @($AppliedIds).Count
        appliedIds = @($AppliedIds | Select-Object -First 40)
        rebootRequired = $false
        message = 'Tweaks locked in.'
    }
    $heavy = @($AppliedIds | Where-Object {
        $_ -match 'transcend|singularity|apex|under-50|full-device|defender|service-baseline|win-perf-nexus|omniscient|background-nuke'
    })
    $networkOnly = (@($AppliedIds).Count -gt 0) -and -not ($AppliedIds | Where-Object { -not ($_ -match 'network|ethernet|wifi|latency') })
    if ($heavy.Count -gt 0) {
        $proof.rebootRequired = $true
        $proof.message = if ($bootOk) {
            'Tweaks locked in. Cold reboot for biggest process drop — do NOT click revert.'
        } else {
            'Tweaks applied — run as Administrator once so boot tasks register.'
        }
    } elseif ($networkOnly) {
        $proof.rebootRequired = $false
        $proof.message = 'Network profile live — no PC restart required.'
    }
    $proofPath = Join-Path $cfg 'apply-proof.json'
    $proof | ConvertTo-Json -Depth 6 | Set-Content $proofPath -Encoding UTF8
    Write-S5Log "APPLY PROOF: processes $before -> $after | health $healthScore% | boot=$bootOk" 'OK'
    return $proof
}
