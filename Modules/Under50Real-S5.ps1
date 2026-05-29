$script:Root = $global:S5Root
$script:DataRoot = $global:S5DataRoot

function Invoke-S5SvchostMergeMax {
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control' -Name 'SvcHostSplitThresholdInKB' -Value 4294967295 -Type DWord -Backup -ErrorAction SilentlyContinue
    Write-S5Log 'SvcHost merge threshold max — fewer svchost after REBOOT' 'OK'
}

function Invoke-S5KillWindowsBloatProcesses {
    $names = @(
        'SearchHost', 'SearchIndexer', 'SearchProtocolHost', 'SearchFilterHost', 'SearchApp',
        'StartMenuExperienceHost', 'WidgetService', 'Widgets', 'ShellExperienceHost',
        'GameBar', 'GameBarPresenceWriter', 'GameBarFTServer', 'XboxPcApp', 'XboxGameBarWidgets',
        'YourPhoneAppProxy', 'PhoneExperienceHost', 'CrossDeviceResume', 'CrossDeviceService',
        'MicrosoftEdgeUpdate', 'Microsoft.SharePoint', 'OneDrive', 'OneDriveStandaloneUpdater',
        'msedge', 'msedgewebview2', 'MicrosoftEdge', 'identity_helper',
        'TextInputHost', 'SystemSettings', 'LockApp', 'Video.UI',
        'SecurityHealthSystray', 'SecurityHealthService', 'MsMpEng', 'NisSrv', 'MpCmdRun',
        'Copilot', 'WidgetsPlatform', 'WebViewHost', 'MicrosoftStartFeedProvider',
        'WindowsCamera', 'Camera', 'CameraApp',
        'OmenCommandCenter', 'OmenCap', 'HPSystemEventUtilityHost', 'TouchpointAnalyticsClient',
        'HPAudioSwitch', 'SysInfoCap', 'HPCommRecovery', 'WildTangentHelperService'
    )
    $path = Join-Path $script:DataRoot 'bloat-processes-null.json'
    if (Test-Path $path) {
        foreach ($n in @(Get-Content $path -Raw | ConvertFrom-Json)) { if ($n) { $names += [string]$n } }
    }
    $k = 0
    foreach ($name in $names | Select-Object -Unique) {
        if (Get-Command Test-S5KeepProcess -ErrorAction SilentlyContinue) {
            if (Test-S5KeepProcess -Name $name) { continue }
        }
        if ($name -match '^(RuntimeBroker|ApplicationFrameHost|explorer|csrss|winlogon|dwm|lsass|services|svchost)$') { continue }
        Get-Process -Name $name -ErrorAction SilentlyContinue | ForEach-Object {
            try { Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue; $k++ } catch { }
        }
    }
    Write-S5Log "Bloat processes stopped now: $k (reboot for permanent low count)" 'OK'
}

function Invoke-S5JunkAnnihilator {
    Write-S5Log '=== Junk file annihilator ===' 'WARN'
    . (Join-Path $script:Root 'Modules\DeepCleanMax-S5.ps1')
    Invoke-S5DeepCleanMax
}

function Invoke-S5Under50Real {
    $before = (Get-Process -ErrorAction SilentlyContinue).Count
    Write-S5Log "=== 5s UNDER 50 REAL v6.2 (started at $before processes) ===" 'WARN'
    Write-S5Log 'Tamper bypass (no Defender app) → services → boot SYSTEM task → cold reboot' 'WARN'

    . (Join-Path $script:Root 'Modules\TamperBypass-S5.ps1')
    Invoke-S5TamperBypass

    . (Join-Path $script:Root 'Modules\BrowserBraveOnly-S5.ps1')
    Invoke-S5BrowserBraveOnly

    . (Join-Path $script:Root 'Modules\StartMenuAnnihilator-S5.ps1')
    Invoke-S5StartMenuAnnihilator

    . (Join-Path $script:Root 'Modules\MicrosoftPurge-S5.ps1')
    Invoke-S5MicrosoftPurge

    . (Join-Path $script:Root 'Modules\CameraOff-S5.ps1')
    Invoke-S5CameraOff

    . (Join-Path $script:Root 'Modules\DefenderLean-S5.ps1')
    Invoke-S5DefenderOffMax

    . (Join-Path $script:Root 'Modules\ServiceBaseline-S5.ps1')
    Invoke-S5ServiceBaselineEnforce

    . (Join-Path $script:Root 'Modules\ProcessRealOpti-S5.ps1')
    Invoke-S5ProcessRealOpti

    . (Join-Path $script:Root 'Modules\ServiceDeepAudit-S5.ps1')
    Invoke-S5ServiceDeepAudit -Aggressive

    . (Join-Path $script:Root 'Modules\StartupAnnihilator-S5.ps1')
    Invoke-S5StartupAnnihilator

    . (Join-Path $script:Root 'Modules\NonEssentialKill-S5.ps1')
    Invoke-S5NonEssentialKill

    . (Join-Path $script:Root 'Modules\ProcessGhostHunter-S5.ps1')
    Invoke-S5GhostProcessHunter

    . (Join-Path $script:Root 'Modules\DebulkUltra-S5.ps1')
    Invoke-S5DebulkUltra

    . (Join-Path $script:Root 'Modules\ProcessNullTrim-S5.ps1')
    Invoke-S5ProcessNullTrim

    Invoke-S5SvchostMergeMax

    foreach ($id in @(
        '5s-svchost-omega-pack', '5s-svchost-mega-pack', '5s-svchost-extreme-pack',
        '5s-shell-nuke-pack', '5s-background-nuke-pack', 'process-ultra-55-pack',
        'disable-widgets-feed', 'win11-widgets-off', 'telemetry-diagtrack-disable',
        'disable-background-apps', 'notifications-toast-off'
    )) {
        Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
    }

    Invoke-S5KillWindowsBloatProcesses
    Invoke-S5JunkAnnihilator

    . (Join-Path $script:Root 'Modules\ServiceBaseline-S5.ps1')
    Register-S5BloatGuardFull
    Invoke-S5VerifyPostOpti

    $after = (Get-Process -ErrorAction SilentlyContinue).Count
    $delta = $before - $after
    Write-S5Log "Processes now: $before → $after (immediate Δ$delta). COLD REBOOT ONCE — expect ~35–55 idle" 'WARN'
    if ($after -gt 55) {
        Write-S5Log 'Above 50 before reboot is NORMAL. Tamper Protection OFF → Apply → reboot. Do NOT Restore services.' 'WARN'
    }
}
