$script:Root = $global:S5Root

function Invoke-S5DeepCleanMax {
    Write-S5Log '=== DEEP CLEAN (logs + temp + empty folders) ===' 'WARN'
    $freed = 0
    $logPaths = @(
        "$env:WINDIR\Logs\CBS",
        "$env:WINDIR\Logs\DISM",
        "$env:WINDIR\Panther",
        "$env:WINDIR\SoftwareDistribution\Download",
        "$env:WINDIR\Temp",
        "$env:WINDIR\Prefetch",
        $env:TEMP,
        "$env:LOCALAPPDATA\Temp",
        "$env:LOCALAPPDATA\Microsoft\Windows\INetCache",
        "$env:LOCALAPPDATA\Microsoft\Windows\Explorer"
    )
    foreach ($p in $logPaths) {
        if (-not (Test-Path $p)) { continue }
        Get-ChildItem $p -Force -ErrorAction SilentlyContinue | ForEach-Object {
            try {
                if ($_.PSIsContainer) { Remove-Item $_.FullName -Recurse -Force -ErrorAction Stop }
                else { Remove-Item $_.FullName -Force -ErrorAction Stop }
                $freed++
            } catch { }
        }
    }
    try { Clear-RecycleBin -Force -ErrorAction SilentlyContinue } catch { }

    $emptyRoots = @(
        (Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu'),
        [Environment]::GetFolderPath('CommonPrograms'),
        [Environment]::GetFolderPath('Programs'),
        "$env:LOCALAPPDATA\Temp",
        $env:TEMP
    )
    . (Join-Path $script:Root 'Modules\StartMenuAnnihilator-S5.ps1')
    foreach ($r in $emptyRoots) {
        if (Test-Path $r) { $freed += Remove-S5EmptyDirectories -Root $r }
    }

    Invoke-S5Tweak -TweakId 'cleanup-temp-files' -ErrorAction SilentlyContinue | Out-Null
    Write-S5Log "Deep clean touched $freed items — reboot for full effect" 'OK'
}
