function Invoke-S5DiscordLean {
    Invoke-S5Tweak -TweakId 'discord-optimize-pack' -ErrorAction SilentlyContinue | Out-Null

    $discordBase = Join-Path $env:APPDATA 'discord'
    $settingsPath = Join-Path $discordBase 'settings.json'
    if (-not (Test-Path $settingsPath)) { return }

    try {
        $json = Get-Content $settingsPath -Raw -Encoding UTF8 | ConvertFrom-Json
        foreach ($pair in @(
            @{ N = 'ENABLE_HARDWARE_ACCELERATION'; V = $false },
            @{ N = 'DISABLE_GAME_ACTIVITY'; V = $true },
            @{ N = 'DISABLE_RPC'; V = $true },
            @{ N = 'MINIMIZE_TO_TRAY'; V = $true },
            @{ N = 'OPEN_ON_STARTUP'; V = $false }
        )) {
            if ($json.PSObject.Properties[$pair.N]) { $json.($pair.N) = $pair.V }
            else { $json | Add-Member -NotePropertyName $pair.N -NotePropertyValue $pair.V }
        }
        $json | ConvertTo-Json -Depth 30 | Set-Content $settingsPath -Encoding UTF8
        Write-S5Log 'Discord lean: less background/RPC — restart Discord once' 'OK'
    } catch {
        Write-S5Log "Discord lean skipped: $_" 'WARN'
    }

    foreach ($sub in @('Discord', 'DiscordCanary', 'DiscordPTB')) {
        Get-Process -Name $sub -ErrorAction SilentlyContinue | Where-Object {
            $_.MainWindowTitle -eq '' -and $_.Id -gt 0
        } | ForEach-Object {
            try { Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue } catch { }
        }
    }
}
