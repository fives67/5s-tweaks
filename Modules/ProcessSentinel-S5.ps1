$script:Root = $global:S5Root

function Update-S5ProcessSentinelScript {
    $scriptPath = Join-Path $script:Root 'Assets\Scripts\5s-process-sentinel.ps1'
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
Stop-S5EdgeProcesses
Invoke-S5NativeEngine -Mode omega -Passes 4 | Out-Null
Invoke-S5ProcessIntelKill | Out-Null
"@
    Set-Content -Path $scriptPath -Value $content -Encoding UTF8
}

function Register-S5ProcessSentinelTask {
    param(
        [int]$IntervalMinutes = 3,
        [int]$DurationHours = 0,
        [switch]$Perpetual
    )
    Update-S5ProcessSentinelScript
    $scriptPath = Join-Path $script:Root 'Assets\Scripts\5s-process-sentinel.ps1'
    if (-not (Test-Path $scriptPath)) { return }
    $taskName = '5sTweaksProcessSentinel'
    try {
        $action = New-ScheduledTaskAction -Execute 'powershell.exe' `
            -Argument "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$scriptPath`""
        $t = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1)
        $mins = [Math]::Max(2, $IntervalMinutes)
        $t.Repetition = (New-TimeSpan -Minutes $mins)
        if ($Perpetual -or $DurationHours -le 0) {
            $t.RepetitionDuration = [TimeSpan]::FromDays(3650)
            $durLabel = 'perpetual'
        } else {
            $t.RepetitionDuration = (New-TimeSpan -Hours $DurationHours)
            $durLabel = "${DurationHours}h"
        }
        $principal = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest
        $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable
        Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $t `
            -Principal $principal -Settings $settings -Force -ErrorAction Stop | Out-Null
        Write-S5Log "Sentinel OMEGA: every ${mins}m ($durLabel)" 'OK'
    } catch {
        Write-S5Log "Sentinel: $_" 'WARN'
    }
}

function Invoke-S5ProcessSentinelNow {
    Register-S5ProcessSentinelTask -IntervalMinutes 3 -Perpetual
    $p = Join-Path $script:Root 'Assets\Scripts\5s-process-sentinel.ps1'
    if (Test-Path $p) { & powershell.exe -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File $p }
}
