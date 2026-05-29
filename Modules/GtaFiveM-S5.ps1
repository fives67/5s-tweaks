$script:Root = $global:S5Root
$script:DataRoot = $global:S5DataRoot

function Invoke-S5GtaSettingsAutoApply {
    . (Join-Path $script:Root 'Modules\FivemUltimate-S5.ps1')
    return Invoke-S5GtaSettingsSafeApply
}

function Invoke-S5GtaSettingsAutoApplyLegacy {
    $settingsPath = Join-Path $env:USERPROFILE 'Documents\Rockstar Games\GTA V\settings.xml'
    if (-not (Test-Path $settingsPath)) {
        Write-S5Log 'GTA settings.xml missing — launch FiveM once, quit to menu, then retry' 'WARN'
        return $false
    }

    $sys = Get-S5SystemProfile
    $tier = 'mid'
    $gpu = $sys.GpuName
    $ram = [double]$sys.RamGb
    if ($ram -lt 8 -or $gpu -match '1050|1650|UHD|Iris') { $tier = 'potato' }
    elseif ($ram -lt 12) { $tier = 'low' }
    elseif ($ram -lt 16) { $tier = 'mid' }
    else { $tier = 'high' }

    $jsonPath = Join-Path $script:DataRoot 'gta-fivem-graphics-tiers.json'
    if (-not (Test-Path $jsonPath)) {
        Write-S5Log 'gta-fivem-graphics-tiers.json not found' 'ERR'
        return $false
    }

    $cfg = Get-Content $jsonPath -Raw | ConvertFrom-Json
    $values = $cfg.tiers.$tier
    if (-not $values) {
        Write-S5Log "Tier $tier not in graphics JSON" 'ERR'
        return $false
    }

    $backupDir = Join-Path $script:Root 'Backups\gta-settings'
    New-Item -ItemType Directory -Path $backupDir -Force | Out-Null
    $backup = Join-Path $backupDir ("settings_{0}.xml" -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
    Copy-Item $settingsPath $backup -Force

    [xml]$doc = Get-Content $settingsPath
    $changed = 0
    foreach ($prop in $values.PSObject.Properties) {
        if ($prop.Name -eq 'label') { continue }
        $name = $prop.Name
        $val = [string]$prop.Value
        $node = $doc.SelectSingleNode("//*[local-name()='$name']")
        if ($node) {
            $node.SetAttribute('value', $val)
            $changed++
        } else {
            $graphics = $doc.SelectSingleNode("//*[local-name()='graphics']")
            if ($graphics) {
                $el = $doc.CreateElement($name)
                $el.SetAttribute('value', $val)
                [void]$graphics.AppendChild($el)
                $changed++
            }
        }
    }
    $doc.Save($settingsPath)

    $gtaDir = Split-Path $settingsPath -Parent
    $cmdPath = Join-Path $gtaDir 'commandline.txt'
    @('-high', '-ignoreDifferentVideoCard') | ForEach-Object {
        if (-not (Test-Path $cmdPath) -or -not (Select-String -Path $cmdPath -Pattern $_ -Quiet)) {
            Add-Content -Path $cmdPath -Value $_ -ErrorAction SilentlyContinue
        }
    }

    Write-S5Log "GTA settings.xml: $changed values applied (tier: $tier). Backup: $backup" 'OK'
    Write-S5Log 'Open FiveM FPS guide in 5s Tweaks for ESC menu + NVIDIA/AMD steps' 'INFO'
    return $true
}
