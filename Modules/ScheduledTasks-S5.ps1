function Invoke-S5DisableBloatScheduledTasks {
    $path = Join-Path $script:DataRoot 'scheduled-tasks-bloat.json'
    if (-not (Test-Path $path)) {
        Write-S5Log 'scheduled-tasks-bloat.json missing' 'WARN'
        return 0
    }
    $cfg = Get-Content $path -Raw | ConvertFrom-Json
    $protected = @($cfg.protectedPatterns)
    $disabled = 0
    $skipped = 0

    foreach ($taskPath in $cfg.tasks) {
        if ($protected | Where-Object { $taskPath -like "*$_*" }) {
            $skipped++
            continue
        }
        try {
            $tn = $taskPath.Trim()
            $result = schtasks /Change /TN $tn /DISABLE 2>&1
            if ($LASTEXITCODE -eq 0) {
                Write-S5Log "Task disabled: $tn"
                $disabled++
            }
        } catch {
            Write-S5Log "Task skip: $taskPath" 'INFO'
        }
    }

    Write-S5Log "Scheduled tasks: $disabled disabled, $skipped protected patterns skipped" 'OK'
    return $disabled
}

function Get-S5ScheduledTaskAudit {
    $all = @(Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object { $_.State -ne 'Disabled' })
    $ready = @($all | Where-Object { $_.State -eq 'Ready' })
    [PSCustomObject]@{
        TotalEnabled = $all.Count
        Ready        = $ready.Count
    }
}
