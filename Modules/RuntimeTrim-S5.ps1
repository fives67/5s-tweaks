$script:Root = $global:S5Root

function Invoke-S5RuntimeTrim {
    Write-S5Log 'Runtime trim' 'INFO'

    foreach ($id in @('debloat-kill-processes', 'idle-process-optimizer', 'memory-standby-clear')) {
        Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
    }

    . (Join-Path $script:Root 'Modules\Edge-S5.ps1')
    Stop-S5EdgeProcesses

    $after = (Get-Process -ErrorAction SilentlyContinue).Count
    Write-S5Log "Runtime trim done — $after processes" 'OK'
}
