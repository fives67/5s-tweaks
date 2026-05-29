$script:Root = $global:S5Root

function Invoke-S5CpuParkOmega {
    . (Join-Path $script:Root 'Modules\Performance-S5.ps1')
    Invoke-S5CoreParkingDisable
    Invoke-S5Tweak -TweakId 'power-ultimate-desktop' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'power-throttling-off' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'disable-dynamic-ticking' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'processor-performance-boost' -ErrorAction SilentlyContinue | Out-Null
    powercfg -setacvalueindex SCHEME_CURRENT SUB_PROCESSOR PERFINCPOL 2 2>$null | Out-Null
    powercfg -setacvalueindex SCHEME_CURRENT SUB_PROCESSOR PERFDECPOL 1 2>$null | Out-Null
    powercfg -setactive SCHEME_CURRENT 2>$null | Out-Null
    Write-S5Log 'CPU park OMEGA — all cores ready on AC' 'OK'
}
