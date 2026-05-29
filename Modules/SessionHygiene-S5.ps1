$script:Root = $global:S5Root

function Invoke-S5SessionHygieneMax {
    Write-S5Log '=== Session hygiene MAX (temp + logs + recycle) ===' 'INFO'
    $freed = 0

    try { Clear-RecycleBin -Force -ErrorAction SilentlyContinue; $freed++ } catch { }

    $paths = @(
        $env:TEMP,
        "$env:LOCALAPPDATA\Temp",
        "$env:WINDIR\Temp",
        "$env:LOCALAPPDATA\Microsoft\Windows\INetCache",
        "$env:LOCALAPPDATA\Microsoft\Windows\Explorer",
        "$env:LOCALAPPDATA\CrashDumps",
        "$env:WINDIR\Logs\CBS",
        "$env:WINDIR\Logs\DISM",
        "$env:WINDIR\Panther",
        "$env:WINDIR\Prefetch",
        "$env:WINDIR\SoftwareDistribution\Download",
        "$env:ProgramData\Microsoft\Windows\WER\ReportQueue"
    )

    foreach ($p in $paths) {
        if (-not (Test-Path $p)) { continue }
        Get-ChildItem $p -Force -ErrorAction SilentlyContinue | ForEach-Object {
            try {
                if ($_.PSIsContainer) { Remove-Item $_.FullName -Recurse -Force -ErrorAction Stop }
                else { Remove-Item $_.FullName -Force -ErrorAction Stop }
                $freed++
            } catch { }
        }
    }

    Invoke-S5Tweak -TweakId 'cleanup-temp-files' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId '5s-junk-cleanup-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId '5s-space-max-pack' -ErrorAction SilentlyContinue | Out-Null

    . (Join-Path $script:Root 'Modules\DeepCleanMax-S5.ps1')
    Invoke-S5DeepCleanMax

    Write-S5Log "Session hygiene MAX: $freed paths touched" 'OK'
}
