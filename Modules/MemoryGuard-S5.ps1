$script:Root = $global:S5Root

function Install-S5MemoryGuardTask {
    $taskName = '5sTweaks-MemoryGuard'
    $worker = @'
param([int]$Threshold = 65)
function Write-S5Log { param($Message, $Level = 'OK') }
$root = Join-Path $env:LOCALAPPDATA '5sTweaks\runtime'
if (-not (Test-Path (Join-Path $root 'Modules\MemoryStandby-S5.ps1'))) { exit 0 }
$global:S5Root = $root
. (Join-Path $root 'Modules\MemoryStandby-S5.ps1')
$os = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
if (-not $os) { exit 0 }
$total = [double]$os.TotalVisibleMemorySize
$free = [double]$os.FreePhysicalMemory
if ($total -le 0) { exit 0 }
$used = [int](100.0 * ($total - $free) / $total)
if ($used -ge $Threshold) { Invoke-S5MemoryStandbyPurge -Mode silent | Out-Null }
'@
    $workerDir = Join-Path $env:LOCALAPPDATA '5sTweaks\tasks'
    New-Item -ItemType Directory -Path $workerDir -Force | Out-Null
    $workerFile = Join-Path $workerDir 'memory-guard.ps1'
    Set-Content -Path $workerFile -Value $worker -Encoding UTF8

    schtasks /Delete /TN $taskName /F 2>$null | Out-Null
    $tr = "powershell.exe -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$workerFile`" -Threshold 65"
    schtasks /Create /TN $taskName /SC MINUTE /MO 3 /RL HIGHEST /F /TR $tr 2>$null | Out-Null
    if ($LASTEXITCODE -eq 0) {
        Write-S5Log 'Memory guard task: checks every 3 min, flushes standby above 65%' 'OK'
    } else {
        Write-S5Log 'Memory guard task not installed — use app while gaming (auto guard still runs)' 'WARN'
    }
}

function Invoke-S5MemoryGuardPack {
    . (Join-Path $script:Root 'Modules\MemoryStandby-S5.ps1')
    Invoke-S5MemoryStandbyPurge -Mode max | Out-Null
    Install-S5MemoryGuardTask
}
