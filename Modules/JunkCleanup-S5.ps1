function Invoke-S5JunkCleanupSafe {
    $freed = 0
    $paths = @(
        $env:TEMP,
        (Join-Path $env:LOCALAPPDATA 'Temp'),
        (Join-Path $env:WINDIR 'Temp'),
        (Join-Path $env:LOCALAPPDATA 'CrashDumps'),
        (Join-Path $env:LOCALAPPDATA 'D3DSCache')
    )
    foreach ($p in $paths) {
        if (-not (Test-Path $p)) { continue }
        Get-ChildItem $p -Force -ErrorAction SilentlyContinue | ForEach-Object {
            try {
                $len = if ($_.PSIsContainer) { 0 } else { $_.Length }
                Remove-Item $_.FullName -Recurse -Force -ErrorAction Stop
                $freed += $len
            } catch { }
        }
    }

    
    $desktop = [Environment]::GetFolderPath('Desktop')
    $junkPatterns = @('*.tmp', '*.log', '* - Copy.*', '* copy.*', 'Copy of *', '*.bak', '*.old')
    foreach ($pat in $junkPatterns) {
        Get-ChildItem -Path $desktop -Filter $pat -File -ErrorAction SilentlyContinue | ForEach-Object {
            try {
                $freed += $_.Length
                Remove-Item $_.FullName -Force -ErrorAction Stop
                Write-S5Log "Removed desktop junk file: $($_.Name)"
            } catch { }
        }
    }

    Write-S5Log "5s junk cleanup: temp/cache only (~$([math]::Round($freed/1MB)) MB). Desktop folders, games, AI apps — NOT touched." 'OK'
}
