$script:Root = $global:S5Root

function Update-S5DailyRenewScript {
    $scriptPath = Join-Path $script:Root 'Assets\Scripts\5s-daily-renew.ps1'
    $dir = Split-Path $scriptPath -Parent
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $rootEsc = $script:Root -replace "'", "''"
    $native = (Join-Path $script:Root 'Tools\5s-engine.exe') -replace "'", "''"
    $content = @"
`$ErrorActionPreference = 'SilentlyContinue'
`$global:S5Root = '$rootEsc'
`$global:S5NativeEngine = '$native'
`$script:Root = `$global:S5Root
`$script:DataRoot = Join-Path `$script:Root 'Data'
. (Join-Path `$script:Root 'Modules\S5-Common.ps1')
. (Join-Path `$script:Root 'Modules\NativeEngine-S5.ps1')
. (Join-Path `$script:Root 'Modules\ProcessIntel-S5.ps1')
. (Join-Path `$script:Root 'Modules\Edge-S5.ps1')
. (Join-Path `$script:Root 'Modules\Performance-S5.ps1')
. (Join-Path `$script:Root 'Modules\ServiceBaseline-S5.ps1')
. (Join-Path `$script:Root 'Modules\DeepCleanMax-S5.ps1')
. (Join-Path `$script:Root 'Modules\BootEnforce-S5.ps1')

Stop-S5EdgeProcesses
Invoke-S5NativeEngine -Mode omega -Passes 10 | Out-Null
for (`$i = 0; `$i -lt 6; `$i++) { Invoke-S5ProcessIntelKill | Out-Null; Start-Sleep -Milliseconds 200 }
Invoke-S5ServiceBaselineEnforce | Out-Null
Invoke-S5ReEnforceRunningBloatServices | Out-Null
try { Invoke-S5MemReductFull } catch { }
Invoke-S5DeepCleanMax | Out-Null
"@
    Set-Content -Path $scriptPath -Value $content -Encoding UTF8
}

function Register-S5DailyRenewTasks {
    Update-S5DailyRenewScript
    $scriptPath = Join-Path $script:Root 'Assets\Scripts\5s-daily-renew.ps1'
    if (-not (Test-Path $scriptPath)) { return }

    $action = New-ScheduledTaskAction -Execute 'powershell.exe' `
        -Argument "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$scriptPath`""
    $principal = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest
    $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries `
        -StartWhenAvailable -ExecutionTimeLimit (New-TimeSpan -Minutes 30)

    foreach ($pair in @(
            @{ Name = '5sTweaksDailyRenew'; At = '04:10' },
            @{ Name = '5sTweaksDailyRenewNoon'; At = '12:30' },
            @{ Name = '5sTweaksDailyRenewEvening'; At = '20:00' }
        )) {
        try {
            $daily = New-ScheduledTaskTrigger -Daily -At $pair.At
            Register-ScheduledTask -TaskName $pair.Name -Action $action -Trigger $daily `
                -Principal $principal -Settings $settings -Force -ErrorAction Stop | Out-Null
            Write-S5Log "Daily RENEW $($pair.At) registered" 'OK'
        } catch { Write-S5Log "Daily renew $($pair.Name): $_" 'WARN' }
    }

    try {
        $logon = New-ScheduledTaskTrigger -AtLogOn
        $logon.Delay = 'PT2M'
        Register-ScheduledTask -TaskName '5sTweaksDailyRenewLogon' -Action $action -Trigger $logon `
            -Principal $principal -Settings $settings -Force -ErrorAction Stop | Out-Null
        Write-S5Log 'Daily RENEW logon: 2 min after sign-in' 'OK'
    } catch { }
}

function Invoke-S5DailyRenewNow {
    Register-S5DailyRenewTasks
    $p = Join-Path $script:Root 'Assets\Scripts\5s-daily-renew.ps1'
    if (Test-Path $p) { & powershell.exe -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File $p }
}

function Invoke-S5DailyRenewPack {
    Write-S5Log '=== DAILY RENEW v2 (3x day + logon + OMEGA) ===' 'WARN'
    Register-S5DailyRenewTasks
    . (Join-Path $script:Root 'Modules\ProcessSentinel-S5.ps1')
    Register-S5ProcessSentinelTask -IntervalMinutes 3 -Perpetual
    Invoke-S5DailyRenewNow
}
