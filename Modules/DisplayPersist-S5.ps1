$script:Root = $global:S5Root
$script:PrefsFile = Join-Path $script:Root 'Config\display-user-prefs.json'
$script:BackupDir = Join-Path $script:Root 'Config\display-backup'

function Get-S5DisplayBackupRegPaths {
    @(
        'HKCU\Control Panel\Desktop',
        'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\VirtualDesktops',
        'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\MonitorSettings',
        'HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers\Configuration',
        'HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers\Connectivity',
        'HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers\ScaleFactors'
    )
}

function Get-S5BrightnessPercent {
    try {
        $b = Get-CimInstance -Namespace root/wmi -ClassName WmiMonitorBrightness -ErrorAction Stop |
            Select-Object -First 1
        if ($b) { return [int]$b.CurrentBrightness }
    } catch { }
    return $null
}

function Set-S5BrightnessPercent {
    param([int]$Percent)
    $Percent = [Math]::Max(1, [Math]::Min(100, $Percent))
    try {
        $mon = Get-CimInstance -Namespace root/wmi -ClassName WmiMonitorBrightnessMethods -ErrorAction Stop |
            Select-Object -First 1
        if ($mon) {
            $mon | Invoke-CimMethod -MethodName WmiSetBrightness -Arguments @{ Timeout = 1; Brightness = $Percent } | Out-Null
            Write-S5Log "Brightness set to $Percent%" 'OK'
            return $true
        }
    } catch {
        Write-S5Log "Set brightness: $_" 'WARN'
    }
    return $false
}

function Save-S5BrightnessPref {
    param([int]$Percent)
    New-Item -ItemType Directory -Path (Split-Path $script:PrefsFile -Parent) -Force | Out-Null
    $prefs = @{
        savedUtc = (Get-Date).ToUniversalTime().ToString('o')
        brightnessPercent = $Percent
        machine = $env:COMPUTERNAME
    }
    if (Test-Path $script:PrefsFile) {
        try {
            $old = Get-Content $script:PrefsFile -Raw | ConvertFrom-Json
            if ($old.PSObject.Properties['restoreBrightnessAfterOpti']) {
                $prefs['restoreBrightnessAfterOpti'] = $old.restoreBrightnessAfterOpti
            }
            if ($old.PSObject.Properties['preserveMonitorLayout']) {
                $prefs['preserveMonitorLayout'] = $old.preserveMonitorLayout
            }
        } catch { }
    }
    $prefs | ConvertTo-Json | Set-Content $script:PrefsFile -Encoding UTF8
}

function Backup-S5DisplayUserPrefs {
    param(
        [switch]$IncludeBrightness,
        [switch]$IncludeMonitorLayout
    )
    if (-not $IncludeBrightness -and -not $IncludeMonitorLayout) {
        $IncludeBrightness = $true
        $IncludeMonitorLayout = $true
    }
    Write-S5Log '=== Backup YOUR display settings ===' 'INFO'
    New-Item -ItemType Directory -Path $script:BackupDir -Force | Out-Null
    New-Item -ItemType Directory -Path (Split-Path $script:PrefsFile -Parent) -Force | Out-Null

    $brightness = $null
    if ($IncludeBrightness) { $brightness = Get-S5BrightnessPercent }

    $prefs = @{
        savedUtc = (Get-Date).ToUniversalTime().ToString('o')
        brightnessPercent = $brightness
        preserveMonitorLayout = [bool]$IncludeMonitorLayout
        restoreBrightnessAfterOpti = [bool]$IncludeBrightness
        machine = $env:COMPUTERNAME
    }
    if (Test-Path $script:PrefsFile) {
        try {
            $old = Get-Content $script:PrefsFile -Raw | ConvertFrom-Json
            if ($null -ne $old.restoreBrightnessAfterOpti) {
                $prefs.restoreBrightnessAfterOpti = [bool]$old.restoreBrightnessAfterOpti
            }
            if ($null -ne $old.preserveMonitorLayout) {
                $prefs.preserveMonitorLayout = [bool]$old.preserveMonitorLayout
            }
        } catch { }
    }
    $prefs | ConvertTo-Json | Set-Content $script:PrefsFile -Encoding UTF8

    $i = 0
    if ($IncludeMonitorLayout) {
        foreach ($regPath in (Get-S5DisplayBackupRegPaths)) {
            if (-not (Test-Path "Registry::$regPath")) { continue }
            $safe = ($regPath -replace '[\\:]+', '_')
            $out = Join-Path $script:BackupDir "$safe.reg"
            try {
                & reg.exe export $regPath $out /y 2>$null | Out-Null
                if (Test-Path $out) { $i++ }
            } catch { }
        }
    }
    Write-S5Log "Display backup: brightness=$brightness% | layout files=$i" 'OK'
}

function Restore-S5DisplayBrightness {
    if (-not (Test-Path $script:PrefsFile)) { return }
    try {
        $prefs = Get-Content $script:PrefsFile -Raw | ConvertFrom-Json
        if ($prefs.PSObject.Properties['restoreBrightnessAfterOpti'] -and $prefs.restoreBrightnessAfterOpti -eq $false) {
            Write-S5Log 'Brightness restore skipped — you chose full manual control' 'INFO'
            return
        }
        $pct = [int]$prefs.brightnessPercent
        if ($pct -lt 1 -or $pct -gt 100) { return }
        Set-S5BrightnessPercent -Percent $pct | Out-Null
    } catch {
        Write-S5Log "Brightness restore: $_" 'WARN'
    }
}

function Restore-S5DisplayRegistry {
    if (-not (Test-Path $script:BackupDir)) { return }
    if (Test-Path $script:PrefsFile) {
        try {
            $prefs = Get-Content $script:PrefsFile -Raw | ConvertFrom-Json
            if ($prefs.PSObject.Properties['preserveMonitorLayout'] -and $prefs.preserveMonitorLayout -eq $false) {
                return
            }
        } catch { }
    }
    $n = 0
    Get-ChildItem $script:BackupDir -Filter '*.reg' -ErrorAction SilentlyContinue | ForEach-Object {
        try {
            & reg.exe import $_.FullName 2>$null | Out-Null
            $n++
        } catch { }
    }
    if ($n -gt 0) { Write-S5Log "Restored monitor layout ($n registry files)" 'OK' }
}

function Restore-S5DisplayUserPrefs {
    Restore-S5DisplayRegistry
    Restore-S5DisplayBrightness
}

function Update-S5DisplayRestoreScript {
    $scriptPath = Join-Path $script:Root 'Assets\Scripts\5s-display-restore.ps1'
    $dir = Split-Path $scriptPath -Parent
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $rootEsc = $script:Root -replace "'", "''"
    @"
`$ErrorActionPreference = 'SilentlyContinue'
`$global:S5Root = '$rootEsc'
`$script:Root = `$global:S5Root
. (Join-Path `$script:Root 'Modules\S5-Common.ps1')
. (Join-Path `$script:Root 'Modules\DisplayPersist-S5.ps1')
Restore-S5DisplayUserPrefs
"@ | Set-Content $scriptPath -Encoding UTF8
}

function Register-S5DisplayPersistBootTask {
    Update-S5DisplayRestoreScript
    $scriptPath = Join-Path $script:Root 'Assets\Scripts\5s-display-restore.ps1'
    if (-not (Test-Path $scriptPath)) { return }
    try {
        $action = New-ScheduledTaskAction -Execute 'powershell.exe' `
            -Argument "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$scriptPath`""
        $t = New-ScheduledTaskTrigger -AtLogOn
        $t.Delay = 'PT45S'
        $principal = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Highest
        $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable
        Register-ScheduledTask -TaskName '5sTweaksDisplayRestore' -Action $action -Trigger $t `
            -Principal $principal -Settings $settings -Force -ErrorAction Stop | Out-Null
        Write-S5Log 'Monitor layout restore scheduled at logon (45s)' 'OK'
    } catch {
        Write-S5Log "Display logon task: $_" 'WARN'
    }
}

function Invoke-S5EnableBrightnessSliderOnly {
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Power' -Name 'EnableBrightnessControl' -Value 1 -Backup -ErrorAction SilentlyContinue
    $pol = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer'
    if (Test-Path $pol) {
        Remove-ItemProperty -Path $pol -Name 'DisableBrightnesSlider' -ErrorAction SilentlyContinue
        Remove-ItemProperty -Path $pol -Name 'NoBrightnesSlider' -ErrorAction SilentlyContinue
    }
    $sysPol = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\System'
    if (-not (Test-Path $sysPol)) { New-Item -Path $sysPol -Force | Out-Null }
    Set-ItemProperty -Path $sysPol -Name 'EnableBrightnessControl' -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
}

function Invoke-S5FixDisplayBrightnessFull {
    Write-S5Log '=== FIX brightness (slider + Fn keys + Settings) ===' 'INFO'
    Invoke-S5EnableBrightnessSliderOnly

    foreach ($svc in @('SensrSvc', 'SensorMonitoringService', 'SensorService')) {
        try {
            $s = Get-Service -Name $svc -ErrorAction SilentlyContinue
            if ($s) {
                Set-Service -Name $svc -StartupType Manual -ErrorAction SilentlyContinue
                if ($s.Status -ne 'Running') { Start-Service -Name $svc -ErrorAction SilentlyContinue }
            }
        } catch { }
    }

    $disp = 'HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerSettings\7516b95f-f776-4464-8c53-06167f40ccfd\8ec4b3a5-6868-48c2-be75-4f3044be88a7'
    foreach ($leaf in @('ACSettingIndex', 'DCSettingIndex')) {
        $p = Join-Path $disp $leaf
        if (-not (Test-Path $p)) { New-Item -Path $p -Force | Out-Null }
        Set-ItemProperty -Path $p -Name 'SettingIndexValue' -Value 2 -Type DWord -Force -ErrorAction SilentlyContinue
    }

    powercfg /setactive SCHEME_CURRENT 2>$null | Out-Null
    powercfg -setacvalueindex SCHEME_CURRENT SUB_VIDEO VIDEOCONLOCK 0 2>$null | Out-Null
    powercfg -setdcvalueindex SCHEME_CURRENT SUB_VIDEO VIDEOCONLOCK 0 2>$null | Out-Null
    powercfg -setactive SCHEME_CURRENT 2>$null | Out-Null

  
    powercfg -setacvalueindex SCHEME_CURRENT SUB_VIDEO ADAPTBRIGHT 0 2>$null | Out-Null
    powercfg -setdcvalueindex SCHEME_CURRENT SUB_VIDEO ADAPTBRIGHT 0 2>$null | Out-Null
    powercfg -setactive SCHEME_CURRENT 2>$null | Out-Null

    $pct = Get-S5BrightnessPercent
    if ($null -ne $pct) {
        Write-S5Log "Brightness control repaired — still at ${pct}% (change anytime)" 'OK'
    } else {
        Write-S5Log 'Brightness control repaired — use Fn keys or Settings → Display' 'OK'
    }
}

function Invoke-S5DisplayPreservePack {
    Backup-S5DisplayUserPrefs -IncludeBrightness -IncludeMonitorLayout
    Invoke-S5FixDisplayBrightnessFull
    Register-S5DisplayPersistBootTask
    Restore-S5DisplayUserPrefs
    Write-S5Log 'Display pack done — you control brightness; layout protected at logon' 'OK'
}

function Invoke-S5DisplayBrightnessFixPack {
    Invoke-S5FixDisplayBrightnessFull
    $pct = Get-S5BrightnessPercent
    if ($null -ne $pct) { Save-S5BrightnessPref -Percent $pct }
    Write-S5Log 'Brightness FIX complete — set any level in 5s or Windows Settings' 'OK'
}
