$script:Root = $global:S5Root

function Invoke-S5LaptopWhisperRuntime {
    $sys = Get-S5SystemProfile
    if (-not $sys.IsLaptop) {
        Write-S5Log 'Desktop detected — use Desktop MAX instead' 'INFO'
        Invoke-S5Tweak -TweakId '5s-memory-guard-pack' -ErrorAction SilentlyContinue | Out-Null
        return
    }
    Write-S5Log '=== Laptop whisper runtime (quiet + low RAM) ===' 'OK'
    foreach ($id in @(
        '5s-memory-guard-pack', '5s-laptop-silent-whisper-pack', '5s-runtime-trim-pack',
        'laptop-cool-and-quiet-plus', 'background-trim-safe', 'disable-background-apps',
        'power-throttling-off', '5s-cpu-park-quiet-pack'
    )) {
        Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
    }
    powercfg /setactive 381b4222-f694-41f0-9685-ff5bb260df2e 2>$null | Out-Null
    Write-S5Log 'Whisper on — plug in + CPU unpark gaming when you launch games' 'OK'
}
