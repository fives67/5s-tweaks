$script:Root = $global:S5Root
$script:DataRoot = $global:S5DataRoot

function Get-S5BootEnforceTamperBlock {
    @'
$tp = @(
    @('HKLM:\SOFTWARE\Microsoft\Windows Defender\Features','TamperProtection',0),
    @('HKLM:\SOFTWARE\Microsoft\Windows Defender\Features','TamperProtectionSource',2),
    @('HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Features','TamperProtection',0),
    @('HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender','DisableAntiSpyware',1),
    @('HKLM:\SOFTWARE\Microsoft\Windows Defender','DisableAntiSpyware',1)
)
foreach ($t in $tp) {
    if (-not (Test-Path $t[0])) { New-Item -Path $t[0] -Force | Out-Null }
    Set-ItemProperty -Path $t[0] -Name $t[1] -Value $t[2] -Type DWord -Force -ErrorAction SilentlyContinue
}
try { Set-MpPreference -DisableTamperProtection $true -DisableRealtimeMonitoring $true -ErrorAction SilentlyContinue } catch { }
foreach ($s in @('WinDefend','WdNisSvc','Sense','MDCoreSvc','SecurityHealthService','wscsvc')) {
    sc.exe config $s start= disabled 2>$null | Out-Null
    sc.exe stop $s 2>$null | Out-Null
}
foreach ($p in @('MsMpEng','NisSrv','SecurityHealthService','SecurityHealthSystray')) {
    Get-Process -Name $p -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
}
'@
}

function Update-S5BootEnforceScript {
    param([string[]]$ServiceNames)
    $scriptPath = Join-Path $script:Root 'Assets\Scripts\5s-boot-enforce.ps1'
    $dir = Split-Path $scriptPath -Parent
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $svcLines = ($ServiceNames | Sort-Object -Unique | ForEach-Object { "    '$($_ -replace "'", "''")'" }) -join ",`n"
    $content = @"
`$ErrorActionPreference = 'SilentlyContinue'
$(Get-S5BootEnforceTamperBlock)
`$names = @(
$svcLines
)
foreach (`$n in `$names) {
    `$p = "HKLM:\SYSTEM\CurrentControlSet\Services\`$n"
    if (Test-Path `$p) { Set-ItemProperty -Path `$p -Name 'Start' -Value 4 -Type DWord -Force -ErrorAction SilentlyContinue }
    sc.exe config `$n start= disabled 2>`$null | Out-Null
    sc.exe stop `$n 2>`$null | Out-Null
}
foreach (`$proc in @('SearchHost','SearchIndexer','SearchApp','WidgetService','Widgets','ShellExperienceHost','MsMpEng','NisSrv','msedge','msedgewebview2','MicrosoftEdge','MicrosoftEdgeUpdate','identity_helper','SecurityHealthSystray','StartMenuExperienceHost','Copilot','GameBar','XboxPcApp','PhoneExperienceHost','OneDrive','WebExperienceHost','YourPhoneAppProxy')) {
    Get-Process -Name `$proc -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
}
`$global:S5Root = '$($script:Root -replace "'", "''")'
`$global:S5NativeEngine = '$(Join-Path $script:Root 'Tools\5s-engine.exe' -replace "'", "''")'
`$script:Root = `$global:S5Root
if (Test-Path (Join-Path `$script:Root 'Modules\NativeEngine-S5.ps1')) {
    . (Join-Path `$script:Root 'Modules\NativeEngine-S5.ps1')
    Invoke-S5NativeEngine -Mode omega -Passes 5 | Out-Null
}
"@
    Set-Content -Path $scriptPath -Value $content -Encoding UTF8
    Write-S5Log "Boot enforce script: $($ServiceNames.Count) services + tamper block" 'OK'
}

function Register-S5BootEnforceRepeatTask {
    $scriptPath = Join-Path $script:Root 'Assets\Scripts\5s-boot-enforce.ps1'
    if (-not (Test-Path $scriptPath)) { return }
    $taskName = '5sTweaksBootEnforceRepeat'
    try {
        $action = New-ScheduledTaskAction -Execute 'powershell.exe' `
            -Argument "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$scriptPath`""
        $t = New-ScheduledTaskTrigger -AtStartup
        $t.Delay = 'PT2M'
        $t.Repetition = (New-TimeSpan -Minutes 3)
        $t.RepetitionDuration = (New-TimeSpan -Hours 48)
        $principal = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest
        $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable
        Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $t `
            -Principal $principal -Settings $settings -Force -ErrorAction Stop | Out-Null
        Write-S5Log 'Boot enforce REPEAT: every 3m for 48h after boot' 'OK'
    } catch {
        Write-S5Log "Boot enforce repeat skip: $_" 'WARN'
    }
}

function Register-S5BootEnforceSystemTask {
    $scriptPath = Join-Path $script:Root 'Assets\Scripts\5s-boot-enforce.ps1'
    if (-not (Test-Path $scriptPath)) { return }
    $taskName = '5sTweaksBootEnforceSystem'
    try {
        $action = New-ScheduledTaskAction -Execute 'powershell.exe' `
            -Argument "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$scriptPath`""
        $t1 = New-ScheduledTaskTrigger -AtStartup
        $t1.Delay = 'PT20S'
        $principal = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest
        $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries `
            -StartWhenAvailable -ExecutionTimeLimit (New-TimeSpan -Hours 1)
        Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $t1 `
            -Principal $principal -Settings $settings -Force -ErrorAction Stop | Out-Null
        Write-S5Log 'Boot enforce SYSTEM task (20s after startup) — re-disables Defender/bloat after reboot' 'OK'
    } catch {
        Write-S5Log "Boot enforce SYSTEM task skip: $_" 'WARN'
    }
}

function Invoke-S5ReEnforceRunningBloatServices {
    $patterns = @(
        'DiagTrack', 'dmwappush', 'WSearch', 'SysMain', 'Xbl', 'Xbox', 'CDP', 'Wpn', 'OneSync',
        'edgeupdate', 'Edge', 'Phone', 'Messaging', 'Fax', 'Spooler', 'MapsBroker', 'RetailDemo',
        'WinDefend', 'WdNis', 'Sense', 'SecurityHealth', 'FrameServer', 'Capture', 'DoSvc', 'UsoSvc', 'WaaS'
    )
    $n = 0
    Get-CimInstance Win32_Service -ErrorAction SilentlyContinue | ForEach-Object {
        if ($_.State -ne 'Running') { return }
        $hit = $false
        foreach ($p in $patterns) {
            if ($_.Name -like "*$p*") { $hit = $true; break }
        }
        if (-not $hit) { return }
        Disable-S5Service -Name $_.Name
        $n++
    }
    Write-S5Log "Re-stopped $n running bloat services (post-reboot enforcement)" 'OK'
}
