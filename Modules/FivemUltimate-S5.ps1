$script:Root = $global:S5Root
$script:DataRoot = $global:S5DataRoot

function Get-S5PrimaryDisplaySize {
    Add-Type @"
using System;
using System.Runtime.InteropServices;
public static class S5Metrics {
    [DllImport("user32.dll")]
    public static extern int GetSystemMetrics(int nIndex);
    public static int Width => GetSystemMetrics(0);
    public static int Height => GetSystemMetrics(1);
}
"@ -ErrorAction SilentlyContinue
    $w = [S5Metrics]::Width
    $h = [S5Metrics]::Height
    if ($w -lt 800 -or $h -lt 600) { $w = 1920; $h = 1080 }
    @{ Width = $w; Height = $h; Aspect = if ($w / [double]$h -gt 2.1) { 3 } elseif ($w / [double]$h -gt 1.6) { 2 } else { 1 } }
}

function Invoke-S5FivemDisplaySafe {
    Write-S5Log '=== FiveM display SAFE (fixes upside-down / errors) ===' 'WARN'

    
    try {
        $base = 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers\Configuration'
        if (Test-Path $base) {
            Get-ChildItem $base -Recurse -ErrorAction SilentlyContinue | Where-Object {
                $_.PSChildName -eq '00' -and $_.Property -contains 'Rotation'
            } | ForEach-Object {
                Set-ItemProperty -Path $_.PSPath -Name 'Rotation' -Value 0 -Type DWord -ErrorAction SilentlyContinue
            }
        }
        Set-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' -Name 'DisablePreviewDesktop' -Value 1 -ErrorAction SilentlyContinue
    } catch { }

    
    Set-S5Reg -Path 'HKCU:\System\GameConfigStore' -Name 'GameDVR_Enabled' -Value 0 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKCU:\System\GameConfigStore' -Name 'GameDVR_FSEBehaviorMode' -Value 0 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKCU:\System\GameConfigStore' -Name 'GameDVR_HonorUserFSEBehaviorMode' -Value 0 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKCU:\System\GameConfigStore' -Name 'GameDVR_DXGIHonorFSEWindowsCompatible' -Value 0 -Backup -ErrorAction SilentlyContinue

    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows\Dwm' -Name 'OverlayTestMode' -Value 0 -ErrorAction SilentlyContinue

    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' -Name 'HwSchMode' -Value 2 -Backup -ErrorAction SilentlyContinue

    Write-S5Log 'Display safe: landscape lock + Game DVR off (FiveM-safe, not Screen Opt reg)' 'OK'
}

function Invoke-S5GtaSettingsSafeApply {
    $settingsPath = Join-Path $env:USERPROFILE 'Documents\Rockstar Games\GTA V\settings.xml'
    if (-not (Test-Path $settingsPath)) {
        Write-S5Log 'settings.xml missing — open FiveM once to main menu, quit, then re-apply' 'WARN'
        return $false
    }

    $sys = Get-S5SystemProfile
    $disp = Get-S5PrimaryDisplaySize
    $tier = 'mid'
    if ($sys.RamGb -lt 8) { $tier = 'potato' }
    elseif ($sys.RamGb -lt 12) { $tier = 'low' }
    elseif ($sys.RamGb -lt 16) { $tier = 'mid' }
    else { $tier = 'high' }

    $jsonPath = Join-Path $script:DataRoot 'gta-fivem-graphics-tiers.json'
    if (-not (Test-Path $jsonPath)) { return $false }

    $cfg = Get-Content $jsonPath -Raw | ConvertFrom-Json
    $values = $cfg.tiers.$tier

    $backupDir = Join-Path $script:Root 'Backups\gta-settings'
    New-Item -ItemType Directory -Path $backupDir -Force | Out-Null
    $backup = Join-Path $backupDir ("settings_safe_{0}.xml" -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
    Copy-Item $settingsPath $backup -Force

    [xml]$doc = Get-Content $settingsPath
    $changed = 0

    
    $videoNames = @{
        ScreenWidth = [string]$disp.Width
        ScreenHeight = [string]$disp.Height
        AspectRatio = [string]$disp.Aspect
        RefreshRate = '60'
        FullscreenMode = '2'
        VSync = '0'
        PauseOnFocusLoss = '0'
        AdapterIndex = '0'
        OutputIndex = '0'
    }
    foreach ($pair in $videoNames.GetEnumerator()) {
        $node = $doc.SelectSingleNode("//*[local-name()='video']/*[local-name()='$($pair.Key)']")
        if (-not $node) {
            $video = $doc.SelectSingleNode("//*[local-name()='video']")
            if (-not $video) {
                $root = $doc.DocumentElement
                $video = $doc.CreateElement('video')
                [void]$root.AppendChild($video)
            }
            $el = $doc.CreateElement($pair.Key)
            $el.SetAttribute('value', $pair.Value)
            [void]$video.AppendChild($el)
            $changed++
        } else {
            $node.SetAttribute('value', $pair.Value)
            $changed++
        }
    }

    $gpu = $sys.GpuName
    if ($gpu) {
        $vcd = $doc.SelectSingleNode("//*[local-name()='video']/*[local-name()='VideoCardDescription']")
        if ($vcd) { $vcd.SetAttribute('value', $gpu); $changed++ }
        else {
            $video = $doc.SelectSingleNode("//*[local-name()='video']")
            if ($video) {
                $el = $doc.CreateElement('VideoCardDescription')
                $el.SetAttribute('value', $gpu)
                [void]$video.AppendChild($el)
                $changed++
            }
        }
    }

    foreach ($prop in $values.PSObject.Properties) {
        if ($prop.Name -eq 'label') { continue }
        $name = $prop.Name
        $val = [string]$prop.Value
        $node = $doc.SelectSingleNode("//*[local-name()='graphics']/*[local-name()='$name']")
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
    @('-high', '-ignoreDifferentVideoCard', '-norestrictions') | ForEach-Object {
        if (-not (Test-Path $cmdPath) -or -not (Select-String -Path $cmdPath -Pattern [regex]::Escape($_) -Quiet)) {
            Add-Content -Path $cmdPath -Value $_ -ErrorAction SilentlyContinue
        }
    }

    Write-S5Log "GTA settings SAFE: $changed values · ${disp.Width}x$($disp.Height) · backup: $backup" 'OK'
    Write-S5Log 'If game was upside-down: delete settings.xml once, launch FiveM to menu, quit, apply again' 'INFO'
    return $true
}

function Invoke-S5FivemUltimateCore {
    $sys = Get-S5SystemProfile
    Write-S5Log '=== 5s FIVEM ULTIMATE core (display + FPS + network) ===' 'WARN'

    Invoke-S5FivemDisplaySafe
    Invoke-S5GtaSettingsSafeApply

    Invoke-S5Tweak -TweakId 'disable-game-dvr-fivem' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'game-mode-enable' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'hags-enable' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'mmcss-games-scheduling-high' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'mmcss-games-gpu-priority' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'mmcss-network-throttle-off' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'power-throttling-off' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'processor-performance-boost' -ErrorAction SilentlyContinue | Out-Null
    Invoke-S5Tweak -TweakId 'timer-resolution-high' -ErrorAction SilentlyContinue | Out-Null

    
    if ($sys.IsLaptop) {
        . (Join-Path $script:Root 'Modules\NetworkLaptopZeroLatency-S5.ps1')
        Invoke-S5NetworkLaptopZeroLatency
    } else {
        . (Join-Path $script:Root 'Modules\NetworkWifiZeroPing-S5.ps1')
        Invoke-S5NetworkAdaptiveZeroPing
    }

    
    . (Join-Path $script:Root 'Modules\SummerHouse-S5.ps1')
    Invoke-S5SummerHouseLatencyPack

    foreach ($id in @(
        'network-tcp-nodelay', 'network-disable-nagle-interfaces', 'network-gaming-full-pack',
        'delivery-optimization-upload-off', 'network-disable-teredo', 'debloat-kill-processes',
        'memory-standby-clear', 'fivem-cache-clear'
    )) {
        Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
    }

    . (Join-Path $script:Root 'Modules\Performance-S5.ps1')
    Invoke-S5FivemGtaProcessBoost -ErrorAction SilentlyContinue
    Invoke-S5MemReductFull -ErrorAction SilentlyContinue

    if ($sys.IsLaptop) {
        . (Join-Path $script:Root 'Modules\GamingSilentThermal-S5.ps1')
        Invoke-S5GamingSilentThermal
        powercfg /setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c 2>$null | Out-Null
        powercfg -setacvalueindex SCHEME_CURRENT SUB_PROCESSOR PROCTHROTTLEMAX 100 2>$null | Out-Null
        powercfg -setacvalueindex SCHEME_CURRENT SUB_PROCESSOR PROCTHROTTLEMIN 100 2>$null | Out-Null
        powercfg -setactive SCHEME_CURRENT 2>$null | Out-Null
        Write-S5Log 'Laptop: plug in charger — 100% CPU on AC for FiveM FPS' 'OK'
    } else {
        Invoke-S5Tweak -TweakId 'tool-core-parking-off' -ErrorAction SilentlyContinue | Out-Null
        Invoke-S5Tweak -TweakId 'power-ultimate-desktop' -ErrorAction SilentlyContinue | Out-Null
    }

    if ($sys.GpuVendor -match 'NVIDIA') {
        Invoke-S5Tweak -TweakId 'gpu-nvidia-full-hint-pack' -ErrorAction SilentlyContinue | Out-Null
        Invoke-S5Tweak -TweakId '5s-nvidia-safe-pack' -ErrorAction SilentlyContinue | Out-Null
    } elseif ($sys.GpuVendor -match 'AMD') {
        Invoke-S5Tweak -TweakId 'gpu-amd-full-hint-pack' -ErrorAction SilentlyContinue | Out-Null
    }

    if ($sys.RamGb -lt 16) {
        Invoke-S5Tweak -TweakId 'service-sysmain-disable' -ErrorAction SilentlyContinue | Out-Null
    }

    Write-S5Log 'FIVEM ULTIMATE done — close FiveM completely, then launch again' 'WARN'
    Write-S5Log 'ESC → Settings: Frame limiter OFF, VSync OFF, DX11, texture budget Normal' 'INFO'
    Write-S5Log 'If error persists: delete Documents\Rockstar Games\GTA V\settings.xml, launch FiveM once, re-apply' 'WARN'
}

function Invoke-S5FivemUltimate {
    . (Join-Path $script:Root 'Modules\FivemGod-S5.ps1')
    Invoke-S5FivemGodMode
}

function Invoke-S5RepairFivemDisplay {
    Write-S5Log '=== FiveM display REPAIR ===' 'WARN'
    Invoke-S5FivemDisplaySafe
    $path = Join-Path $env:USERPROFILE 'Documents\Rockstar Games\GTA V\settings.xml'
    $backups = Join-Path $script:Root 'Backups\gta-settings'
    if (Test-Path $backups) {
        $latest = Get-ChildItem $backups -Filter 'settings*.xml' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
        if ($latest) {
            Copy-Item $latest.FullName $path -Force
            Write-S5Log "Restored settings.xml from backup: $($latest.Name)" 'OK'
        }
    }
    Invoke-S5GtaSettingsSafeApply
}
