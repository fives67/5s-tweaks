function Invoke-S5KillAllBloatProcessLists {
    $merged = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($file in @('bloat-processes.json', 'bloat-processes-extended.json', 'bloat-processes-ultra100.json', 'bloat-processes-elite55.json')) {
        $path = Join-Path $script:DataRoot $file
        if (-not (Test-Path $path)) { continue }
        foreach ($n in @(Get-Content $path -Raw | ConvertFrom-Json)) {
            if ($n) { [void]$merged.Add([string]$n.Trim()) }
        }
    }
    [void]$merged.Add('SearchApp')
    [void]$merged.Add('SearchHost')
    [void]$merged.Add('SearchIndexer')
    [void]$merged.Add('msedgewebview2')
    [void]$merged.Add('WidgetService')
    [void]$merged.Add('StartMenuExperienceHost')

    foreach ($name in $merged) {
        if (Get-Command Test-S5KeepProcess -ErrorAction SilentlyContinue) {
            if (Test-S5KeepProcess -Name $name) { continue }
        }
        Get-Process -Name $name -ErrorAction SilentlyContinue | ForEach-Object {
            try { Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue } catch { }
        }
    }
    Write-S5Log "APEX process kill: $($merged.Count) targets scanned" 'OK'
}

function Invoke-S5ProcessApex {
    $sys = Get-S5SystemProfile
    $procBefore = (Get-Process -ErrorAction SilentlyContinue).Count
    Write-S5Log '=== 5s APEX process trim (insane low — laptop optimized) ===' 'WARN'

    . (Join-Path $script:Root 'Modules\ProcessRealOpti-S5.ps1')
    Invoke-S5ProcessRealOpti

    . (Join-Path $script:Root 'Modules\ServiceDeepAudit-S5.ps1')
    $auditCount = Invoke-S5ServiceDeepAudit -LaptopOnly:$sys.IsLaptop -Aggressive

    foreach ($id in @(
        '5s-svchost-omega-pack', '5s-svchost-mega-pack', '5s-svchost-extreme-pack',
        'process-ultra-55-pack', '5s-shell-nuke-pack', '5s-background-nuke-pack'
    )) {
        Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
    }

    if ($sys.IsLaptop) {
        . (Join-Path $script:Root 'Modules\LaptopSilent-S5.ps1')
        Invoke-S5LaptopSilentWhisper
        Invoke-S5LaptopGamingOnAc
    }

    . (Join-Path $script:Root 'Modules\ProcessNullTrim-S5.ps1')
    Invoke-S5ProcessNullTrim

    . (Join-Path $script:Root 'Modules\ProcessGhostHunter-S5.ps1')
    Invoke-S5GhostProcessHunter

    Invoke-S5KillAllBloatProcessLists
    Invoke-S5KillBloatProcesses

    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' -Name 'SystemResponsiveness' -Value 0 -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' -Name 'NetworkThrottlingIndex' -Value 0xffffffff -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management' -Name 'DisablePagingExecutive' -Value 1 -ErrorAction SilentlyContinue

    Register-S5BloatGuardLogonTask

    Assert-S5CriticalBloatServicesOff

    $procAfter = (Get-Process -ErrorAction SilentlyContinue).Count
    $dir = Join-Path $script:Root 'Config'
    @{
        apex = $true
        laptop = $sys.IsLaptop
        auditDisabled = $auditCount
        processBefore = $procBefore
        processAfter = $procAfter
        utc = (Get-Date).ToUniversalTime().ToString('o')
        targetIdle = if ($sys.IsLaptop) { '35-55' } else { '30-50' }
    } | ConvertTo-Json | Set-Content (Join-Path $dir 'process-apex-report.json') -Encoding UTF8

    Write-S5Log "APEX complete — audit disabled $auditCount extra services" 'OK'
    Write-S5Log "Processes now: $procAfter · COLD REBOOT · laptop idle target ~35-55" 'WARN'
}
