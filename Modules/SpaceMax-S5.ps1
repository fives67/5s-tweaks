function Get-S5FolderSizeMb {
    param([string]$Path)
    if (-not (Test-Path $Path)) { return 0 }
    try {
        $bytes = (Get-ChildItem $Path -Recurse -Force -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum
        return [math]::Round($bytes / 1MB, 1)
    } catch { return 0 }
}

function Invoke-S5SpaceMaxCleanup {
    Write-S5Log '=== 5s Space MAX cleanup ===' 'WARN'
    $freed = 0.0

    Invoke-S5Tweak -TweakId '5s-junk-cleanup-pack' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId '5s-summer-pc-cleanup-pack' -ErrorAction SilentlyContinue | Out-Null

    $paths = @(
        $env:TEMP,
        "$env:WINDIR\Temp",
        "$env:LOCALAPPDATA\Temp",
        "$env:LOCALAPPDATA\Microsoft\Windows\INetCache",
        "$env:LOCALAPPDATA\Microsoft\Windows\WebCache",
        "$env:LOCALAPPDATA\CrashDumps",
        "$env:LOCALAPPDATA\D3DSCache",
        "$env:LOCALAPPDATA\NVIDIA\DXCache",
        "$env:LOCALAPPDATA\NVIDIA\GLCache",
        "$env:LOCALAPPDATA\AMD\DxCache",
        "$env:LOCALAPPDATA\Packages\Microsoft.Windows.ContentDeliveryManager_cw5n1h2txyewy\LocalState\Assets",
        "$env:WINDIR\SoftwareDistribution\Download",
        "$env:WINDIR\Prefetch",
        "$env:WINDIR\Logs\CBS",
        "$env:PROGRAMDATA\Microsoft\Windows\WER"
    )

    foreach ($p in $paths) {
        if (-not (Test-Path $p)) { continue }
        $before = Get-S5FolderSizeMb $p
        Get-ChildItem $p -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
        $freed += $before
        Write-S5Log "Cleared: $p (~$before MB)" 'OK'
    }

    try {
        Clear-RecycleBin -Force -ErrorAction SilentlyContinue
        Write-S5Log 'Recycle bin emptied' 'OK'
    } catch { }

    try {
        Start-Process -FilePath 'cleanmgr.exe' -ArgumentList '/d', 'C:', '/VERYLOWDISK' -Wait -WindowStyle Hidden -ErrorAction SilentlyContinue
        Write-S5Log 'Windows Disk Cleanup (C:) finished' 'OK'
    } catch { }

    try {
        Dism.exe /Online /Cleanup-Image /StartComponentCleanup /Quiet 2>$null | Out-Null
        Write-S5Log 'Windows component store trim (DISM) started' 'OK'
    } catch { }

    $thumb = "$env:LOCALAPPDATA\Microsoft\Windows\Explorer"
    if (Test-Path $thumb) {
        Get-ChildItem $thumb -Filter 'thumbcache_*.db' -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
        Write-S5Log 'Thumbnail cache cleared' 'OK'
    }

    try {
        Remove-Item "$env:WINDIR\SoftwareDistribution\DataStore\Logs\*" -Force -ErrorAction SilentlyContinue
    } catch { }

    try {
        $old = (Get-Date).AddDays(-7)
        Get-ChildItem "$env:WINDIR\SoftwareDistribution\Download" -Recurse -ErrorAction SilentlyContinue |
            Where-Object { $_.LastWriteTime -lt $old } |
            Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
    } catch { }

    ipconfig /flushdns 2>$null | Out-Null
    Write-S5Log "Space MAX done — ~$([math]::Round($freed)) MB+ reclaimed (varies). Reboot if DISM ran." 'WARN'
}
