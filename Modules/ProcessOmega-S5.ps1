$script:Root = $global:S5Root

function Invoke-S5ProcessOmegaTrim {
    Write-S5Log '=== 5s PROCESS HYPERION — native C + PowerShell ===' 'WARN'
    $before = (Get-Process -ErrorAction SilentlyContinue).Count

    try {
        . (Join-Path $script:Root 'Modules\NativeEngine-S5.ps1')
        $native = Invoke-S5NativeEngineOmega -Passes 18
        if ($native -and $native.after -gt 0) { $before = [int]$native.before }
    } catch { Write-S5Log "Native engine: $_" 'WARN' }

    try {
        . (Join-Path $script:Root 'Modules\HpOemTrim-S5.ps1')
        Invoke-S5HpOemTrim | Out-Null
    } catch { Write-S5Log "HP trim: $_" 'WARN' }

    . (Join-Path $script:Root 'Modules\ProcessIntel-S5.ps1')
    for ($pass = 1; $pass -le 10; $pass++) {
        $k = Invoke-S5ProcessIntelKill
        if ($k -gt 0) { Write-S5Log "HYPERION pass $pass: INTEL killed $k" 'OK' }
        Start-Sleep -Milliseconds 280
    }

    for ($round = 1; $round -le 5; $round++) {
        try {
            . (Join-Path $script:Root 'Modules\Under50Real-S5.ps1')
            Invoke-S5KillWindowsBloatProcesses
        } catch { }
        Start-Sleep -Milliseconds 200
    }

    try {
        . (Join-Path $script:Root 'Modules\ProcessNullTrim-S5.ps1')
        Invoke-S5ProcessNullTrim -ErrorAction SilentlyContinue
    } catch { }

    try {
        . (Join-Path $script:Root 'Modules\ProcessGhostHunter-S5.ps1')
        Invoke-S5GhostProcessHunter -ErrorAction SilentlyContinue
    } catch { }

    try {
        . (Join-Path $script:Root 'Modules\Performance-S5.ps1')
        Invoke-S5MemReductFull
    } catch { }

    try {
        Invoke-S5DisableBloatStartupEntries -ErrorAction SilentlyContinue
    } catch { }

  . (Join-Path $script:Root 'Modules\ProcessIntel-S5.ps1')
    Invoke-S5ProcessIntelKill | Out-Null

    $after = (Get-Process -ErrorAction SilentlyContinue).Count
    Write-S5Log "PROCESS HYPERION: $before → $after processes (cold reboot for permanent)" 'OK'
    return @{ before = $before; after = $after }
}
