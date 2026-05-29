function Invoke-S5ProcessGoat {
    Write-S5Log '=== 5s GOAT process trim (final layer) ===' 'WARN'

    . (Join-Path $script:Root 'Modules\ProcessProGamer-S5.ps1')
    Invoke-S5ProcessProGamer

    foreach ($id in @(
        '5s-shell-nuke-pack',
        'process-nuclear-idle-pack',
        'process-extreme-idle-pack',
        '5s-background-nuke-pack',
        'windows-features-trim-pack'
    )) {
        Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
    }

    foreach ($svc in @('WbioSrvc', 'RetailDemo', 'MapsBroker', 'PimIndexMaintenanceSvc', 'SharedAccess', 'RemoteRegistry', 'Fax')) {
        Disable-S5Service -Name $svc
    }

    . (Join-Path $script:Root 'Modules\BackgroundNuke-S5.ps1')
    Invoke-S5BackgroundNuke
    Invoke-S5KillBloatProcesses

    Write-S5Log 'GOAT trim complete — REBOOT · idle target ~28–48' 'WARN'
}
