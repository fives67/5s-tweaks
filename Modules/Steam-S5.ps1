function Get-S5SteamPath {
    $paths = @(
        (Join-Path ${env:ProgramFiles(x86)} 'Steam'),
        (Join-Path $env:ProgramFiles 'Steam'),
        (Join-Path $env:LOCALAPPDATA 'Steam')
    )
    foreach ($p in $paths) {
        if (Test-Path (Join-Path $p 'steam.exe')) { return $p }
    }
    return $null
}

function Install-S5NoSteamWebHelper {
    param(
        [string]$ReleaseUrl = 'https://github.com/Aetopia/NoSteamWebHelper/releases/download/v5.0.2/umpdc.dll'
    )
    $steam = Get-S5SteamPath
    if (-not $steam) {
        Write-S5Log 'Steam not found. Install Steam first or set path manually.' 'WARN'
        return $false
    }

    $dest = Join-Path $steam 'umpdc.dll'
    $backup = Join-Path $steam 'umpdc.dll.5sbackup'
    try {
        if (Test-Path $dest) {
            Copy-Item $dest $backup -Force -ErrorAction SilentlyContinue
            Write-S5Log "Backed up existing umpdc.dll to umpdc.dll.5sbackup"
        }
        $temp = Join-Path $env:TEMP ("umpdc_{0}.dll" -f [guid]::NewGuid().ToString('N'))
        Write-S5Log "Downloading NoSteamWebHelper (Aetopia) v5.0.2..."
        Invoke-WebRequest -Uri $ReleaseUrl -OutFile $temp -UseBasicParsing -TimeoutSec 120
        Copy-Item $temp $dest -Force
        Remove-Item $temp -Force -ErrorAction SilentlyContinue
        Write-S5Log "Installed umpdc.dll → $dest" 'OK'
        Write-S5Log 'Restart Steam. WebHelper disabled while in-game (~500MB RAM saved).' 'INFO'
        Write-S5Log 'Source: https://github.com/Aetopia/NoSteamWebHelper' 'INFO'
        return $true
    } catch {
        Write-S5Log "Steam WebHelper install failed: $_" 'ERR'
        return $false
    }
}

function Remove-S5NoSteamWebHelper {
    $steam = Get-S5SteamPath
    if (-not $steam) { return }
    $dest = Join-Path $steam 'umpdc.dll'
    $backup = Join-Path $steam 'umpdc.dll.5sbackup'
    if (Test-Path $backup) {
        Copy-Item $backup $dest -Force
        Write-S5Log 'Restored umpdc.dll from backup'
    } elseif (Test-Path $dest) {
        Remove-Item $dest -Force
        Write-S5Log 'Removed umpdc.dll'
    }
}
