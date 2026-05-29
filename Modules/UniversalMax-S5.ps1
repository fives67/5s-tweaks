$script:Root = $global:S5Root

function Invoke-S5UniversalMaxOpti {
    Write-S5Log '=== 5s UNIVERSAL MAX (any Windows PC) ===' 'WARN'

    . (Join-Path $script:Root 'Modules\Under50Real-S5.ps1')
    Invoke-S5Under50Real

    . (Join-Path $script:Root 'Modules\AutoHeal-S5.ps1')
    Invoke-S5AutoHeal -MaxPasses 3 -AggressiveServices

    $cfg = Join-Path $script:Root 'Config'
    if (-not (Test-Path $cfg)) { New-Item -ItemType Directory -Path $cfg -Force | Out-Null }
    @{
        universalMaxUtc = (Get-Date).ToUniversalTime().ToString('o')
        processCount = (Get-Process -ErrorAction SilentlyContinue).Count
        note = '5s verified automatically — see opti-health.json'
    } | ConvertTo-Json | Set-Content (Join-Path $cfg 'universal-max.json') -Encoding UTF8

    Write-S5Log 'UNIVERSAL MAX complete — 5s verified your PC automatically' 'OK'
}
