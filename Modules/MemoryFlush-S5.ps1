$script:Root = $global:S5Root

function Invoke-S5MemoryFlushMax {
    Write-S5Log '=== 5s Memory flush MAX ===' 'OK'
    . (Join-Path $script:Root 'Modules\MemoryStandby-S5.ps1')
    Invoke-S5MemoryStandbyPurge -Mode max | Out-Null
    Invoke-S5Tweak -TweakId 'background-trim-safe' -ErrorAction SilentlyContinue | Out-Null
    if (Test-Path (Join-Path $script:Root 'Modules\NativeEngine-S5.ps1')) {
        . (Join-Path $script:Root 'Modules\NativeEngine-S5.ps1')
        try { Invoke-S5NativeEngine -Mode omega -Passes 1 | Out-Null } catch { }
    }
    Write-S5Log 'Memory flush MAX done — check Free RAM in Task Manager' 'OK'
}
