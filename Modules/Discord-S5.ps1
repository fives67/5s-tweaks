$script:Root = $global:S5Root

function Invoke-S5DiscordOptimize {
    param([switch]$KeepStartup)

    $discordBase = Join-Path $env:APPDATA 'discord'
    if (-not (Test-Path $discordBase)) {
        Write-S5Log 'Discord folder not found — install from discord.com/download first' 'WARN'
        return
    }

    $settingsPath = Join-Path $discordBase 'settings.json'
    if (Test-Path $settingsPath) {
        $backup = "$settingsPath.5s-backup"
        Copy-Item $settingsPath $backup -Force -ErrorAction SilentlyContinue
        try {
            $json = Get-Content $settingsPath -Raw -Encoding UTF8 | ConvertFrom-Json
            if ($json.PSObject.Properties['ENABLE_HARDWARE_ACCELERATION']) {
                $json.ENABLE_HARDWARE_ACCELERATION = $false
            } else {
                $json | Add-Member -NotePropertyName 'ENABLE_HARDWARE_ACCELERATION' -NotePropertyValue $false
            }
            if ($json.PSObject.Properties['DISABLE_GAME_ACTIVITY']) {
                $json.DISABLE_GAME_ACTIVITY = $true
            } else {
                $json | Add-Member -NotePropertyName 'DISABLE_GAME_ACTIVITY' -NotePropertyValue $true
            }
            $json | ConvertTo-Json -Depth 30 | Set-Content $settingsPath -Encoding UTF8
            Write-S5Log 'Discord: settings updated — restart Discord from Start menu' 'OK'
        } catch {
            if (Test-Path $backup) { Copy-Item $backup $settingsPath -Force }
            Write-S5Log "Discord settings skipped (restored backup): $_" 'WARN'
        }
    }

    $gpuCache = Join-Path $discordBase 'GPUCache'
    if (Test-Path $gpuCache) {
        Remove-Item "$gpuCache\*" -Recurse -Force -ErrorAction SilentlyContinue
        Write-S5Log 'Discord: cleared GPU cache only (client stays installed)'
    }

    Write-S5Log 'Discord was NOT removed. If missing: reinstall from discord.com/download' 'INFO'
    Write-S5Log 'Startup unchanged — Discord stays in your keep list' 'INFO'
}
