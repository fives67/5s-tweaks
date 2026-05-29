$script:Root = $global:S5Root

function Invoke-S5SingularityOpti {
    Write-S5Log '╔══════════════════════════════════════════╗' 'WARN'
    Write-S5Log '║   5s SINGULARITY — maximum optimization   ║' 'WARN'
    Write-S5Log '╚══════════════════════════════════════════╝' 'WARN'

    $before = (Get-Process -ErrorAction SilentlyContinue).Count

    . (Join-Path $script:Root 'Modules\ApexTyrant-S5.ps1')
    Invoke-S5ApexTyrantOpti

    . (Join-Path $script:Root 'Modules\ProcessIntel-S5.ps1')
    Invoke-S5ProcessIntelAudit | Out-Null
    Invoke-S5ProcessIntelKill | Out-Null
    Invoke-S5DisableBloatStartupEntries

    . (Join-Path $script:Root 'Modules\StartupAnnihilator-S5.ps1')
    Invoke-S5StartupAnnihilator -ErrorAction SilentlyContinue

    . (Join-Path $script:Root 'Modules\ProcessSentinel-S5.ps1')
    Register-S5ProcessSentinelTask

    foreach ($id in @(
        '5s-shell-nuke-pack', '5s-background-nuke-pack', '5s-junk-annihilator-pack',
        '5s-deep-clean-max-pack', 'scheduled-tasks-bloat-disable'
    )) {
        Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
    }

    try {
        . (Join-Path $script:Root 'Modules\ProcessOmega-S5.ps1')
        Invoke-S5ProcessOmegaTrim | Out-Null
    } catch { }

    try {
        . (Join-Path $script:Root 'Modules\ApplyProof-S5.ps1')
        Invoke-S5ApplyProof -AppliedIds @('5s-singularity-pack') -ProcessBefore $before | Out-Null
    } catch { }

    $after = (Get-Process -ErrorAction SilentlyContinue).Count
    Write-S5Log "SINGULARITY complete: $before → $after processes (cold reboot for permanent)" 'OK'
}
