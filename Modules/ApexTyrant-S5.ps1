$script:Root = $global:S5Root

function Register-S5ApexEnforceLoopTask {
    $scriptPath = Join-Path $script:Root 'Assets\Scripts\5s-boot-enforce.ps1'
    if (-not (Test-Path $scriptPath)) { return }
    $taskName = '5sTweaksApexEnforceLoop'
    try {
        $action = New-ScheduledTaskAction -Execute 'powershell.exe' `
            -Argument "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$scriptPath`""
        $t = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1)
        $t.Repetition = (New-TimeSpan -Minutes 5)
        $t.RepetitionDuration = (New-TimeSpan -Hours 3)
        $principal = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest
        $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable
        Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $t `
            -Principal $principal -Settings $settings -Force -ErrorAction Stop | Out-Null
        Write-S5Log 'APEX enforce loop (every 5m for 3h, SYSTEM)' 'OK'
    } catch {
        Write-S5Log "APEX loop task skip: $_" 'WARN'
    }
}

function Invoke-S5DisableExtraScheduledBloat {
    $patterns = @(
        '\Microsoft\Windows\Application Experience\',
        '\Microsoft\Windows\Customer Experience Improvement Program\',
        '\Microsoft\Windows\DiskFootprint\',
        '\Microsoft\Windows\Feedback\',
        '\Microsoft\Windows\Maps\',
        '\Microsoft\Windows\PushToInstall\',
        '\Microsoft\Windows\RetailDemo\',
        '\Microsoft\Windows\Windows Error Reporting\',
        '\Microsoft\Windows\CloudExperienceHost\',
        '\Microsoft\Windows\Shell\FamilySafety',
        '\MicrosoftEdgeUpdate'
    )
    $n = 0
    foreach ($task in Get-ScheduledTask -ErrorAction SilentlyContinue) {
        $path = $task.TaskPath + $task.TaskName
        $hit = $false
        foreach ($p in $patterns) {
            if ($path -like "*$p*") { $hit = $true; break }
        }
        if (-not $hit) { continue }
        try {
            Disable-ScheduledTask -TaskName $task.TaskName -TaskPath $task.TaskPath -ErrorAction Stop | Out-Null
            $n++
        } catch { }
    }
    Write-S5Log "APEX: disabled $n extra scheduled tasks" 'OK'
}

function Invoke-S5ApexTyrantOpti {
    Write-S5Log '=== 5s APEX TYRANT (beyond Universal MAX) ===' 'WARN'

    . (Join-Path $script:Root 'Modules\UniversalMax-S5.ps1')
    Invoke-S5UniversalMaxOpti

    Invoke-S5DisableExtraScheduledBloat

    foreach ($id in @(
        '5s-process-apex-pack', '5s-svchost-omega-pack', '5s-background-nuke-pack',
        'scheduled-tasks-bloat-disable', 'disable-background-apps', 'telemetry-diagtrack-disable'
    )) {
        Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
    }

    Register-S5ApexEnforceLoopTask

    . (Join-Path $script:Root 'Modules\BootEnforce-S5.ps1')
    Register-S5BootEnforceSystemTask
    Register-S5BootEnforceRepeatTask

    Write-S5Log 'APEX TYRANT complete — reboot for full effect' 'OK'
}
