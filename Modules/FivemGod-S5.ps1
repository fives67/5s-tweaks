$script:Root = $global:S5Root
$script:DataRoot = $global:S5DataRoot

function Invoke-S5FivemSessionRegistry {
    Write-S5Log 'FiveM session regs: responsiveness + GPU scheduling' 'OK'
    $paths = @(
        @{ P = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'; N = 'SystemResponsiveness'; V = 0 },
        @{ P = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'; N = 'NetworkThrottlingIndex'; V = 0xffffffff },
        @{ P = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games'; N = 'GPU Priority'; V = 8 },
        @{ P = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games'; N = 'Priority'; V = 6 },
        @{ P = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games'; N = 'Scheduling Category'; V = 'High'; T = 'String' },
        @{ P = 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers'; N = 'HwSchMode'; V = 2 },
        @{ P = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management'; N = 'LargeSystemCache'; V = 0 },
        @{ P = 'HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl'; N = 'Win32PrioritySeparation'; V = 38 },
        @{ P = 'HKCU:\Software\Microsoft\GameBar'; N = 'AllowAutoGameMode'; V = 1 },
        @{ P = 'HKCU:\Software\Microsoft\GameBar'; N = 'AutoGameModeEnabled'; V = 1 },
        @{ P = 'HKCU:\System\GameConfigStore'; N = 'GameDVR_Enabled'; V = 0 },
        @{ P = 'HKCU:\System\GameConfigStore'; N = 'GameDVR_FSEBehaviorMode'; V = 0 }
    )
    foreach ($r in $paths) {
        if ($r.T -eq 'String') {
            Set-S5Reg -Path $r.P -Name $r.N -Value $r.V -Backup -ErrorAction SilentlyContinue
        } else {
            Set-S5Reg -Path $r.P -Name $r.N -Value $r.V -Backup -ErrorAction SilentlyContinue
        }
    }
}

function Invoke-S5FivemMemoryCpuLow {
    $sys = Get-S5SystemProfile
    Write-S5Log 'FiveM low CPU/RAM: trim + heap + compression off' 'OK'
    try { Disable-MMAgent -MemoryCompression -ErrorAction SilentlyContinue } catch { }
    Invoke-S5Tweak -TweakId 'memory-standby-clear' -ErrorAction SilentlyContinue | Out-Null
    . (Join-Path $script:Root 'Modules\Performance-S5.ps1')
    Invoke-S5MemReductFull -ErrorAction SilentlyContinue
    $heapMb = if ($sys.RamGb -ge 32) { 2048 } elseif ($sys.RamGb -ge 16) { 1536 } elseif ($sys.RamGb -ge 12) { 1200 } else { 819 }
    $gtaDir = Join-Path $env:USERPROFILE 'Documents\Rockstar Games\GTA V'
    $cmdPath = Join-Path $gtaDir 'commandline.txt'
    $lines = @("-heap $heapMb", '-high', '-ignoreDifferentVideoCard', '-norestrictions', '-malloc=system')
    if (Test-Path $gtaDir) {
        $existing = @()
        if (Test-Path $cmdPath) { $existing = @(Get-Content $cmdPath -ErrorAction SilentlyContinue) }
        foreach ($line in $lines) {
            if ($existing -notcontains $line) { $existing += $line }
        }
        Set-Content -Path $cmdPath -Value ($existing | Select-Object -Unique) -Encoding ASCII
        Write-S5Log "commandline.txt: heap ${heapMb}MB for your $($sys.RamGb)GB RAM" 'OK'
    }
    Disable-S5Service -Name 'SysMain' -ErrorAction SilentlyContinue
}

function Invoke-S5GtaSettingsGodApply {
    . (Join-Path $script:Root 'Modules\FivemUltimate-S5.ps1')
    $ok = Invoke-S5GtaSettingsSafeApply
    if ($ok) { return $true }
    $sys = Get-S5SystemProfile
    $tier = if ($sys.RamGb -lt 10) { 'competitive' } elseif ($sys.RamGb -lt 14) { 'potato' } else { 'mid' }
    $settingsPath = Join-Path $env:USERPROFILE 'Documents\Rockstar Games\GTA V\settings.xml'
    if (-not (Test-Path $settingsPath)) { return $false }
    $jsonPath = Join-Path $script:DataRoot 'gta-fivem-graphics-tiers.json'
    if (-not (Test-Path $jsonPath)) { return $false }
    $cfg = Get-Content $jsonPath -Raw | ConvertFrom-Json
    if (-not $cfg.tiers.$tier) { return $ok }
    $values = $cfg.tiers.$tier
    [xml]$doc = Get-Content $settingsPath
    $changed = 0
    foreach ($prop in $values.PSObject.Properties) {
        if ($prop.Name -eq 'label') { continue }
        $node = $doc.SelectSingleNode("//*[local-name()='graphics']/*[local-name()='$($prop.Name)']")
        if ($node) { $node.SetAttribute('value', [string]$prop.Value); $changed++ }
    }
    $doc.Save($settingsPath)
    Write-S5Log "GTA GOD tier '$tier': $changed graphics values (max smooth / low CPU)" 'OK'
    return $true
}

function Invoke-S5FivemBackgroundSilence {
    $stopped = 0
    foreach ($n in @(
        'SearchHost', 'SearchIndexer', 'WidgetService', 'Widgets', 'GameBar', 'GameBarPresenceWriter',
        'PhoneExperienceHost', 'YourPhoneAppProxy', 'Copilot', 'MicrosoftEdgeUpdate', 'msedge',
        'OneDrive', 'Microsoft.SharePoint', 'RuntimeBroker'
    )) {
        Get-Process -Name $n -ErrorAction SilentlyContinue | ForEach-Object {
            try { Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue; $stopped++ } catch { }
        }
    }
    Write-S5Log "Background silence: stopped $stopped bloat processes before FiveM" 'OK'
}

function Update-S5FivemSessionGuardScript {
    $scriptPath = Join-Path $script:Root 'Assets\Scripts\5s-fivem-session-guard.ps1'
    $dir = Split-Path $scriptPath -Parent
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    @'
$ErrorActionPreference = 'SilentlyContinue'
$playing = @('FiveM', 'FiveM_GTAProcess', 'GTA5', 'GTAV', 'CitizenFX') | ForEach-Object {
    if (Get-Process -Name $_ -ErrorAction SilentlyContinue) { $true }
}
if (-not ($playing | Where-Object { $_ })) { exit 0 }
foreach ($n in @('FiveM', 'FiveM_GTAProcess', 'GTA5', 'GTAV', 'CitizenFX')) {
    Get-Process -Name $n -ErrorAction SilentlyContinue | ForEach-Object {
        try { $_.PriorityClass = 'High' } catch { }
    }
}
$keep = 'FiveM|GTA|Citizen|brave|Discord|steam|Rockstar|nvcontainer|audiodg|explorer|5sTweaks'
Get-Process -ErrorAction SilentlyContinue | Where-Object {
    $_.Id -gt 4 -and $_.Name -notmatch $keep -and $_.Name -notmatch '^(svchost|csrss|lsass|dwm|winlogon|services)$'
} | ForEach-Object {
    try {
        $_.PriorityClass = 'BelowNormal'
        $_.MinWorkingSet = 1; $_.MaxWorkingSet = 1
    } catch { }
}
'@ | Set-Content -Path $scriptPath -Encoding UTF8
}

function Register-S5FivemSessionGuardTask {
    Update-S5FivemSessionGuardScript
    $scriptPath = Join-Path $script:Root 'Assets\Scripts\5s-fivem-session-guard.ps1'
    if (-not (Test-Path $scriptPath)) { return }
    $taskName = '5sTweaksFivemSessionGuard'
    try {
        $action = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$scriptPath`""
        $trigger = New-ScheduledTaskTrigger -AtLogOn
        $trigger.Repetition = (New-TimeSpan -Minutes 2)
        $trigger.RepetitionDuration = (New-TimeSpan -Days 3650)
        $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable
        Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger -Settings $settings -Force -ErrorAction Stop | Out-Null
        Write-S5Log 'FiveM session guard: every 2 min while logged in (boosts game, lowers background)' 'OK'
    } catch {
        Write-S5Log "FiveM session guard task skip: $_" 'WARN'
    }
}

function Invoke-S5FivemGodMode {
    Write-S5Log '=== 5s FIVEM GOD (smooth · low CPU/RAM · session guard) ===' 'WARN'
    Invoke-S5FivemSessionRegistry
    Invoke-S5FivemMemoryCpuLow
    . (Join-Path $script:Root 'Modules\FivemUltimate-S5.ps1')
    Invoke-S5FivemDisplaySafe
    Invoke-S5GtaSettingsGodApply
    Invoke-S5FivemUltimateCore
    Invoke-S5FivemBackgroundSilence
    Register-S5FivemSessionGuardTask
    . (Join-Path $script:Root 'Modules\Performance-S5.ps1')
    Invoke-S5FivemGtaProcessBoost -ErrorAction SilentlyContinue
    Write-S5Log 'FIVEM GOD done — launch FiveM. Session guard keeps CPU/RAM low while you play.' 'OK'
    Write-S5Log 'ESC → Graphics: Frame limiter OFF, VSync OFF, population minimum, DX11' 'INFO'
}
