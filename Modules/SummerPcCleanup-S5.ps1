function Invoke-S5SummerPcCleanup {
    Write-S5Log '=== 5s Summer PC cleanup ===' 'INFO'

    Invoke-S5Tweak -TweakId '5s-junk-cleanup-pack' -ErrorAction SilentlyContinue | Out-Null

    $paths = @(
        "$env:TEMP\*",
        "$env:WINDIR\Temp\*",
        "$env:WINDIR\Prefetch\*"
    )
    foreach ($p in $paths) {
        Remove-Item $p -Recurse -Force -ErrorAction SilentlyContinue
    }
    New-Item -ItemType Directory -Path "$env:WINDIR\Temp" -Force -ErrorAction SilentlyContinue | Out-Null

    Get-ChildItem "$env:WINDIR\Logs" -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue

    ipconfig /flushdns 2>$null | Out-Null
    Write-S5Log 'Summer cleanup: temp, prefetch, Windows Logs folder, DNS flush (event viewer logs kept)' 'OK'
}

function Invoke-S5SummerLatencyRegs {
    . (Join-Path $script:Root 'Modules\SummerHouse-S5.ps1')
    Invoke-S5SummerHouseLatencyPack
    $dir = Join-Path $script:DataRoot 'SummerHouse\Regs'
    if (Test-Path $dir) {
        Get-ChildItem $dir -Filter 'SummerHouse*.reg' -ErrorAction SilentlyContinue | ForEach-Object {
            Import-S5SummerHouseReg $_.Name | Out-Null
        }
    }
    $bat = Get-ChildItem -Path (Join-Path $script:DataRoot '..') -Recurse -Filter 'SummerHouse RemoveInputDelay.bat' -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($bat) {
        Write-S5Log 'Advanced input delay script available in Assets — use admin CMD if needed' 'INFO'
    }
    Write-S5Log 'Summer latency regs applied' 'OK'
}

function Invoke-S5SummerImportAllRegs {
    . (Join-Path $script:Root 'Modules\SummerHouse-S5.ps1')
    $dir = Join-Path $script:DataRoot 'SummerHouse\Regs'
    if (-not (Test-Path $dir)) {
        Write-S5Log 'No SummerHouse\Regs folder' 'WARN'
        return
    }
    $ok = 0
    $fail = 0
    Get-ChildItem $dir -Filter '*.reg' | ForEach-Object {
        if (Import-S5SummerHouseReg $_.Name) { $ok++ } else { $fail++ }
    }
    Write-S5Log "Summer reg import: $ok ok, $fail skipped/failed — reboot recommended" 'WARN'
}
