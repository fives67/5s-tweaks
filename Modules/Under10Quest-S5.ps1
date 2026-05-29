$script:Root = $global:S5Root

function Invoke-S5Under10Quest {
    $before = (Get-Process -ErrorAction SilentlyContinue).Count
    Write-S5Log '╔══════════════════════════════════════════════════╗' 'WARN'
    Write-S5Log '║   5s UNDER 10 QUEST — LOWEST PROCESS COUNT        ║' 'WARN'
    Write-S5Log '╚══════════════════════════════════════════════════╝' 'WARN'
    Write-S5Log "Started at $before processes. Windows needs core processes — aim 12–35 idle after cold reboot." 'WARN'

    . (Join-Path $script:Root 'Modules\Under50Real-S5.ps1')
    Invoke-S5Under50Real

    foreach ($id in @(
        '5s-process-elite-42-pack', '5s-process-elite-48-pack', '5s-svchost-omega-pack',
        '5s-svchost-ultra-pack', '5s-process-omniscient-pack', '5s-background-nuke-pack',
        '5s-non-essential-kill-pack', '5s-ghost-process-kill-pack', '5s-null-process-trim-pack',
        'advanced-disable-search-indexing', 'service-sysmain-disable', 'scheduled-tasks-bloat-disable',
        'disable-background-apps', 'idle-process-optimizer', 'debloat-kill-processes'
    )) {
        Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
    }

    . (Join-Path $script:Root 'Modules\ProcessOmega-S5.ps1')
    Invoke-S5ProcessOmegaTrim | Out-Null

    Invoke-S5KillWindowsBloatProcesses
    Invoke-S5SvchostMergeMax
    Invoke-S5SvchostMergeMax

    . (Join-Path $script:Root 'Modules\NativeEngine-S5.ps1')
    Invoke-S5NativeEngineOmega -Passes 20 | Out-Null

    . (Join-Path $script:Root 'Modules\BootEnforce-S5.ps1')
    Register-S5BootEnforceSystemTask
    Register-S5BootEnforceRepeatTask

    $after = (Get-Process -ErrorAction SilentlyContinue).Count
    Write-S5Log "UNDER 10 QUEST: $before → $after now. COLD REBOOT — expect lowest idle your hardware allows (~12–35)." 'WARN'
}
