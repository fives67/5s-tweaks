function Invoke-S5ServicesUltraTrim {
    param([switch]$SkipPrintAndSearchOnLaptop)

    $sys = Get-S5SystemProfile
    Invoke-S5Tweak -TweakId 'services-safe-tier' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'services-aggressive-tier' -ErrorAction SilentlyContinue | Out-Null

    $ultraPath = Join-Path $script:DataRoot 'services-ultra-trim.json'
    if (-not (Test-Path $ultraPath)) {
        Write-S5Log 'services-ultra-trim.json missing' 'WARN'
        return
    }
    $ultra = Get-Content $ultraPath | ConvertFrom-Json
    if ($sys.IsLaptop -and $SkipPrintAndSearchOnLaptop) {
        $skip = @('WSearch', 'Spooler', 'PrintNotify', 'LanmanWorkstation')
        $ultra = $ultra | Where-Object { $_ -notin $skip }
    }
    Invoke-S5DisableServicesFromList -Names $ultra
    Write-S5Log 'Ultra services trim applied — REBOOT to see process drop' 'WARN'
}
