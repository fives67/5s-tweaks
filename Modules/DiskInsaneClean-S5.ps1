$script:Root = $global:S5Root

function Invoke-S5DiskInsaneClean {
    Write-S5Log '=== 5s Disk insane clean ===' 'OK'

    . (Join-Path $script:Root 'Modules\SessionHygiene-S5.ps1')
    Invoke-S5SessionHygieneMax

    . (Join-Path $script:Root 'Modules\DeepCleanMax-S5.ps1')
    Invoke-S5DeepCleanMax

    $paths = @(
        "$env:SystemRoot\SoftwareDistribution\Download",
        "$env:SystemRoot\Logs",
        "$env:LOCALAPPDATA\Microsoft\Windows\Explorer",
        "$env:LOCALAPPDATA\Microsoft\Windows\INetCache",
        "$env:LOCALAPPDATA\CrashDumps"
    )
    foreach ($p in $paths) {
        if (-not (Test-Path $p)) { continue }
        Get-ChildItem -LiteralPath $p -Force -ErrorAction SilentlyContinue |
            Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
    }

    try {
        Clear-RecycleBin -Force -ErrorAction SilentlyContinue
    } catch {
        cmd /c "rd /s /q %systemdrive%\`$Recycle.bin" 2>$null | Out-Null
    }

    Write-S5Log 'Disk insane clean finished — use Windows Disk Cleanup for component store if needed' 'OK'
}

function Invoke-S5DiskOpenWindowsCleaner {
    $cleanmgr = Join-Path $env:SystemRoot 'System32\cleanmgr.exe'
    if (Test-Path $cleanmgr) {
        Start-Process -FilePath $cleanmgr -ErrorAction SilentlyContinue
        Write-S5Log 'Opened Windows Disk Cleanup' 'OK'
    } else {
        Write-S5Log 'cleanmgr.exe not found' 'WARN'
    }
}
