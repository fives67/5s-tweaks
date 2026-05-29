$script:DataRoot = $global:S5DataRoot
$script:Root = $global:S5Root

function Get-S5UniversalDisableServiceNames {
    $set = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($file in @('services-universal-disable.json', 'services-laptop-bloat.json')) {
        $path = Join-Path $script:DataRoot $file
        if (-not (Test-Path $path)) { continue }
        foreach ($n in @(Get-Content $path -Raw | ConvertFrom-Json)) {
            if ($n) { [void]$set.Add([string]$n.Trim()) }
        }
    }
    @($set)
}

function Export-S5ServiceBaseline {
    $disabled = [System.Collections.Generic.List[string]]::new()
    $svcRoot = 'HKLM:\SYSTEM\CurrentControlSet\Services'
    if (Test-Path $svcRoot) {
        Get-ChildItem $svcRoot -ErrorAction SilentlyContinue | ForEach-Object {
            $start = (Get-ItemProperty -Path $_.PSPath -Name 'Start' -ErrorAction SilentlyContinue).Start
            if ($null -ne $start -and [int]$start -eq 4) {
                $disabled.Add($_.PSChildName)
            }
        }
    }
    $cfg = Join-Path $script:Root 'Config'
    if (-not (Test-Path $cfg)) { New-Item -ItemType Directory -Path $cfg -Force | Out-Null }
    $hostFile = Join-Path $cfg "service-baseline-$($env:COMPUTERNAME).json"
    $masterFile = Join-Path $cfg 'service-baseline-master.json'
    $payload = @{
        hostname = $env:COMPUTERNAME
        capturedUtc = (Get-Date).ToUniversalTime().ToString('o')
        disabledCount = $disabled.Count
        disabled = @($disabled | Sort-Object -Unique)
        note = 'Services already disabled on this PC — 5s re-applies these on every machine + after reboot.'
    }
    $json = $payload | ConvertTo-Json -Depth 5
    Set-Content -Path $hostFile -Value $json -Encoding UTF8
    Set-Content -Path $masterFile -Value $json -Encoding UTF8
    Write-S5Log "Service baseline captured: $($disabled.Count) disabled on $($env:COMPUTERNAME) → Config\service-baseline-$($env:COMPUTERNAME).json" 'OK'
    return @($disabled)
}

function Get-S5MergedServiceDisableList {
    $set = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($n in Get-S5UniversalDisableServiceNames) { [void]$set.Add($n) }
    foreach ($n in Export-S5ServiceBaseline) { [void]$set.Add($n) }
    $cfg = Join-Path $script:Root 'Config'
    foreach ($file in @('service-baseline-master.json', "service-baseline-$($env:COMPUTERNAME).json")) {
        $path = Join-Path $cfg $file
        if (-not (Test-Path $path)) { continue }
        try {
            $doc = Get-Content $path -Raw | ConvertFrom-Json
            foreach ($n in @($doc.disabled)) {
                if ($n) { [void]$set.Add([string]$n) }
            }
        } catch { }
    }
    @($set)
}

function Update-S5BloatGuardScript {
    param([string[]]$ServiceNames)
    $scriptPath = Join-Path $script:Root 'Assets\Scripts\5s-bloat-guard.ps1'
    if (-not (Test-Path (Split-Path $scriptPath -Parent))) { return }
    . (Join-Path $script:Root 'Modules\BootEnforce-S5.ps1')
    Update-S5BootEnforceScript -ServiceNames $ServiceNames
    Register-S5BootEnforceSystemTask
    $tamperBlock = Get-S5BootEnforceTamperBlock
    $svcLines = ($ServiceNames | Sort-Object -Unique | ForEach-Object { "    '$($_ -replace "'", "''")'" }) -join ",`n"
    $content = @"
`$ErrorActionPreference = 'SilentlyContinue'
$tamperBlock
`$names = @(
$svcLines
)
foreach (`$n in `$names) {
    `$p = "HKLM:\SYSTEM\CurrentControlSet\Services\`$n"
    if (Test-Path `$p) {
        Set-ItemProperty -Path `$p -Name 'Start' -Value 4 -Type DWord -Force -ErrorAction SilentlyContinue
    }
    sc.exe config `$n start= disabled 2>`$null | Out-Null
    sc.exe stop `$n 2>`$null | Out-Null
}
foreach (`$proc in @(
    'SearchHost', 'SearchIndexer', 'WidgetService', 'Widgets', 'GameBar', 'MsMpEng', 'NisSrv', 'MpCmdRun',
    'MicrosoftEdgeUpdate', 'msedge', 'msedgewebview2', 'MicrosoftEdge', 'identity_helper',
    'SecurityHealthSystray', 'SecurityHealthService', 'PhoneExperienceHost', 'YourPhoneAppProxy',
    'Copilot', 'StartMenuExperienceHost', 'WindowsCamera', 'Camera', 'LockApp'
)) {
    Get-Process -Name `$proc -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
}
"@
    Set-Content -Path $scriptPath -Value $content -Encoding UTF8
    Write-S5Log "Bloat guard script updated ($($ServiceNames.Count) services)" 'OK'
}

function Register-S5BloatGuardLogonTask {
    $taskName = '5sTweaksBloatGuard'
    $scriptPath = Join-Path $script:Root 'Assets\Scripts\5s-bloat-guard.ps1'
    if (-not (Test-Path $scriptPath)) { return }
    try {
        $action = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$scriptPath`""
        $trigger = New-ScheduledTaskTrigger -AtLogOn
        $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable
        Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger -Settings $settings -Force -ErrorAction Stop | Out-Null
        Write-S5Log 'Bloat guard logon task registered' 'OK'
    } catch {
        Write-S5Log "Bloat guard logon task skip: $_" 'WARN'
    }
}

function Register-S5BloatGuardStartupTask {
    $taskName = '5sTweaksBloatGuardBoot'
    $scriptPath = Join-Path $script:Root 'Assets\Scripts\5s-bloat-guard.ps1'
    if (-not (Test-Path $scriptPath)) { return }
    try {
        $action = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$scriptPath`""
        $trigger = New-ScheduledTaskTrigger -AtStartup
        $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable
        Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger -Settings $settings -Force -ErrorAction Stop | Out-Null
        Write-S5Log 'Bloat guard STARTUP task registered' 'OK'
    } catch {
        Write-S5Log "Bloat guard startup task skip: $_" 'WARN'
    }
}

function Register-S5BloatGuardFull {
    $names = Get-S5MergedServiceDisableList
    Update-S5BloatGuardScript -ServiceNames $names
    Register-S5BloatGuardLogonTask
    Register-S5BloatGuardStartupTask
    . (Join-Path $script:Root 'Modules\BootEnforce-S5.ps1')
    Register-S5BootEnforceRepeatTask
    Invoke-S5ReEnforceRunningBloatServices
}

function Invoke-S5ServiceBaselineEnforce {
    Write-S5Log '=== SERVICE BASELINE ENFORCE (your PC + universal disable list) ===' 'WARN'
    $names = Get-S5MergedServiceDisableList
    $n = 0
    foreach ($svc in $names) {
        if ([string]::IsNullOrWhiteSpace($svc)) { continue }
        Disable-S5Service -Name $svc
        $n++
    }
    Assert-S5CriticalBloatServicesOff
    Register-S5BloatGuardFull
    Write-S5Log "Service baseline enforced: $n service entries (registry Start=4 + sc disabled)" 'OK'
    return $n
}

function Invoke-S5VerifyPostOpti {
    Write-S5Log '=== POST-OPTI VERIFICATION ===' 'INFO'
    $mustOff = @(
        'WinDefend', 'WdNisSvc', 'Sense', 'SysMain', 'DiagTrack', 'WSearch',
        'edgeupdate', 'edgeupdatem', 'FrameServer', 'XblAuthManager', 'CDPSvc'
    )
    $stillRunning = [System.Collections.Generic.List[string]]::new()
    foreach ($svc in $mustOff) {
        $s = Get-Service -Name $svc -ErrorAction SilentlyContinue
        if ($s -and $s.Status -eq 'Running') { $stillRunning.Add($svc) }
    }
    if ($stillRunning.Count -gt 0) {
        Write-S5Log "STILL RUNNING (Tamper Protection OFF? then reboot): $($stillRunning -join ', ')" 'WARN'
        foreach ($s in $stillRunning) { Disable-S5Service -Name $s }
    } else {
        Write-S5Log 'Critical bloat services: all stopped' 'OK'
    }
    $edgeProcs = @(Get-Process -ErrorAction SilentlyContinue | Where-Object {
        $_.Name -match '^(msedge|msedgewebview2|MicrosoftEdge)' -and $_.Name -notmatch 'webview'
    })
    if ($edgeProcs.Count -gt 0) {
        Write-S5Log "Edge processes still alive: $($edgeProcs.Name -join ', ') — re-run Edge remove after reboot" 'WARN'
    }
    $defProcs = Get-Process -Name 'MsMpEng', 'NisSrv', 'SecurityHealthService' -ErrorAction SilentlyContinue
    if ($defProcs) {
        Write-S5Log 'Defender still running — run Apply again (tamper bypass), then FULL shutdown + power on' 'WARN'
        . (Join-Path $script:Root 'Modules\TamperBypass-S5.ps1')
        Invoke-S5TamperBypass
    }
    $top = Get-Process -ErrorAction SilentlyContinue |
        Group-Object Name | Sort-Object Count -Descending | Select-Object -First 12
    Write-S5Log 'Top process names (count):' 'INFO'
    foreach ($g in $top) {
        Write-S5Log "  $($g.Name): $($g.Count)" 'INFO'
    }
    $total = (Get-Process -ErrorAction SilentlyContinue).Count
    Write-S5Log "Process total now: $total — cold REBOOT required for real drop (svchost merge + services)" 'WARN'
}
