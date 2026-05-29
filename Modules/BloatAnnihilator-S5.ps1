$script:Root = $global:S5Root

function Invoke-S5BloatAnnihilator {
    Write-S5Log '╔══════════════════════════════════════════════════╗' 'WARN'
    Write-S5Log '║  BLOAT ANNIHILATOR v4 — MAX REMOVAL              ║' 'WARN'
    Write-S5Log '╚══════════════════════════════════════════════════╝' 'WARN'

    $before = (Get-Process -ErrorAction SilentlyContinue).Count

    . (Join-Path $script:Root 'Modules\SessionHygiene-S5.ps1')
    Invoke-S5SessionHygieneMax

    . (Join-Path $script:Root 'Modules\OfficeRemove-S5.ps1')
    Invoke-S5OfficeAnnihilate

    . (Join-Path $script:Root 'Modules\CopilotAnnihilate-S5.ps1')
    Invoke-S5CopilotAnnihilate

    . (Join-Path $script:Root 'Modules\NativeEngine-S5.ps1')
    for ($w = 1; $w -le 3; $w++) {
        Invoke-S5NativeEngineOmega -Passes 22 | Out-Null
    }

    . (Join-Path $script:Root 'Modules\Edge-S5.ps1')
    Invoke-S5EdgeAnnihilate

    . (Join-Path $script:Root 'Modules\MicrosoftPurge-S5.ps1')
    Invoke-S5MicrosoftPurge

    . (Join-Path $script:Root 'Modules\DebulkUltra-S5.ps1')
    Invoke-S5DebulkUltra

    . (Join-Path $script:Root 'Modules\StartMenuAnnihilator-S5.ps1')
    Invoke-S5StartMenuAnnihilator

    . (Join-Path $script:Root 'Modules\StartupAnnihilator-S5.ps1')
    Invoke-S5StartupAnnihilator

    . (Join-Path $script:Root 'Modules\NonEssentialKill-S5.ps1')
    Invoke-S5NonEssentialKill -ErrorAction SilentlyContinue

    . (Join-Path $script:Root 'Modules\Under50Real-S5.ps1')
    for ($r = 1; $r -le 8; $r++) {
        Invoke-S5KillWindowsBloatProcesses
        Start-Sleep -Milliseconds 150
    }

    . (Join-Path $script:Root 'Modules\ProcessIntel-S5.ps1')
    for ($p = 1; $p -le 15; $p++) {
        $k = Invoke-S5ProcessIntelKill
        if ($k -gt 0) { Write-S5Log "INTEL $p: $k killed" 'OK' }
        Start-Sleep -Milliseconds 120
    }
    Invoke-S5DisableBloatStartupEntries | Out-Null

    . (Join-Path $script:Root 'Modules\DeepCleanMax-S5.ps1')
    Invoke-S5DeepCleanMax

    Invoke-S5NativeEngineOmega -Passes 14 | Out-Null

    . (Join-Path $script:Root 'Modules\BootEnforce-S5.ps1')
    Invoke-S5ReEnforceRunningBloatServices

    $after = (Get-Process -ErrorAction SilentlyContinue).Count
    Write-S5Log "BLOAT ANNIHILATOR v4: $before -> $after processes" 'OK'
}
