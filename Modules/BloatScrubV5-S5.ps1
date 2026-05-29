$script:Root = $global:S5Root

function Invoke-S5BloatScrubV5 {
    Write-S5Log 'Bloat scrub v5' 'WARN'

    . (Join-Path $script:Root 'Modules\BloatAnnihilator-S5.ps1')
    Invoke-S5BloatAnnihilator

    foreach ($id in @(
        '5s-hp-oem-trim-pack', '5s-junk-annihilator-pack', '5s-debulk-ultra-pack',
        '5s-background-nuke-pack', '5s-shell-nuke-pack', 'debloat-kill-processes',
        'idle-process-optimizer', '5s-startup-annihilator-pack'
    )) {
        Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
    }

    Write-S5Log 'Bloat scrub v5 done' 'OK'
}
