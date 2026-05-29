function Invoke-S5CursorLean {
    $cursorRoaming = Join-Path $env:APPDATA 'Cursor'
    if (Test-Path $cursorRoaming) {
        foreach ($cache in @('Cache', 'CachedData', 'Code Cache', 'GPUCache')) {
            $p = Join-Path $cursorRoaming $cache
            if (Test-Path $p) {
                Remove-Item "$p\*" -Recurse -Force -ErrorAction SilentlyContinue
            }
        }
        Write-S5Log 'Cursor: cleared caches (keeps your install)' 'OK'
    }

    $run = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
    foreach ($name in @('Cursor', 'cursor')) {
        if (Test-Path $run) {
            Remove-ItemProperty -Path $run -Name $name -Force -ErrorAction SilentlyContinue
        }
    }

    Get-Process -Name 'Cursor' -ErrorAction SilentlyContinue | Where-Object {
        $_.ProcessName -eq 'Cursor' -and [string]::IsNullOrWhiteSpace($_.MainWindowTitle)
    } | ForEach-Object {
        try { Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue } catch { }
    }

    Write-S5Log 'Cursor lean: no startup run entry — open Cursor manually when needed' 'OK'
}
