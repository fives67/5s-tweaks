$script:Root = $global:S5Root

function Invoke-S5TranscendV21 {
    Write-S5Log '=== 5s TRANSCEND v21 FINAL ===' 'WARN'
    Invoke-S5Tweak -TweakId '5s-transcend-pack' -ErrorAction SilentlyContinue | Out-Null
    foreach ($id in @(
        '5s-bloat-ultra-v20-pack', '5s-network-esports-pack', '5s-memory-guard-pack',
        '5s-cpu-park-omega-pack', '5s-ultimate-gaming-pack', '5s-feel-ultra-pack'
    )) {
        Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
    }
    Write-S5Log 'TRANSCEND v21 complete — reboot once' 'OK'
}
