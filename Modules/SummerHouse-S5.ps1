$script:DataRoot = $global:S5DataRoot

function Get-S5KeepProcessNames {
    $path = Join-Path $script:DataRoot 'apps-keep-list.json'
    if (-not (Test-Path $path)) { return @() }
    $j = Get-Content $path -Raw | ConvertFrom-Json
    @($j.processNames) + @($j.startupRunKeys)
}

function Test-S5KeepProcess {
    param([string]$Name)
    $keep = Get-S5KeepProcessNames
    foreach ($k in $keep) {
        if ($Name -like "$k*") { return $true }
    }
    return $false
}

function Import-S5SummerHouseReg {
    param([string]$FileName)
    $dir = Join-Path $script:DataRoot 'SummerHouse\Regs'
    $path = Join-Path $dir $FileName
    if (-not (Test-Path $path)) {
        return $false
    }
    $out = reg import "`"$path`"" 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-S5Log "Imported: $FileName" 'OK'
        return $true
    }
    Write-S5Log "Reg import $FileName : $out" 'WARN'
    return $false
}

function Invoke-S5SummerHouseLatencyPack {
    $regs = @(
        'Disable_Network_Throttling_Index.reg',
        'FIX_Input_Delay.reg',
        'ReduceInputDelay.reg',
        'latency.reg',
        'Input.reg',
        'Lower Delay.reg',
        'Mouse tweak.reg',
        'Keyboard tweak.reg',
        '28 Hex - Lowest Input Latency.reg',
        'SummerHouse CursorBlink.reg',
        'SummerHouse Disable Hibernation.reg',
        'SummerHouse Disable Notfi.reg',
        'SummerHouse Disable Prefetcher.reg',
        '9. Windows Settings Tweaks.reg'
    )
    $n = 0
    foreach ($r in $regs) { if (Import-S5SummerHouseReg $r) { $n++ } }
    if ($n -eq 0) {
        . (Join-Path $script:Root 'Modules\SummerHouseInline-S5.ps1')
        Invoke-S5SummerHouseLatencyInline
    }
    Write-S5Log '5s latency pack applied' 'OK'
}

function Invoke-S5SummerHouseSystemPack {
    $regs = @(
        'Optimize ALL Windows Settings.reg',
        'Disable Extra Unnecessary Services.reg',
        'Disable Diagnostics & Telemetry Services.reg',
        'Disable Xbox Services.reg',
        'Background Apps Windows 11 DISABLE.reg',
        'Disable Maps.reg',
        'Game_Priority_Optimizations.reg'
    )
    $n = 0
    foreach ($r in $regs) { if (Import-S5SummerHouseReg $r) { $n++ } }
    if ($n -eq 0) {
        . (Join-Path $script:Root 'Modules\SummerHouseInline-S5.ps1')
        Invoke-S5SummerHouseSystemInline
        Invoke-S5SummerHousePcCleanupInline
    }
    Invoke-S5Tweak -TweakId 'scheduled-tasks-bloat-disable' -ErrorAction SilentlyContinue | Out-Null
    Write-S5Log '5s system pack applied — reboot recommended' 'WARN'
}

function Invoke-S5SummerHousePowerPack {
    $regs = @(
        'Boost PC Responsiveness.reg',
        'Increase PC Responsiveness.reg',
        'Increase System Resposiveness.reg',
        'Fix Stutters & lag.reg'
    )
    $n = 0
    foreach ($r in $regs) { if (Import-S5SummerHouseReg $r) { $n++ } }
    if ($n -eq 0) {
        . (Join-Path $script:Root 'Modules\SummerHouseInline-S5.ps1')
        Invoke-S5SummerHousePowerInline
    } else {
        powercfg /setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c 2>$null | Out-Null
    }
    Write-S5Log '5s power/responsiveness pack applied' 'OK'
}

function Invoke-S5SummerHouseNvidiaSafePack {
    Import-S5SummerHouseReg 'Unhide SILK Smoothness (PC Only).reg' | Out-Null
    Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' -Name 'HwSchMode' -Value 2 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKCU:\Software\NVIDIA Corporation\Global\NVTweak' -Name 'Gestalt' -Value 1 -Backup -ErrorAction SilentlyContinue
    Write-S5Log 'NVIDIA safe registry pack (use NVIDIA Guide for Control Panel steps)' 'OK'
    Write-S5Log 'Open NVIDIA Control Panel → Manage 3D → Global: Low Latency On, VSync Off, Max perf' 'INFO'
}

function Invoke-S5SummerHouseFivemPack {
    . (Join-Path $script:Root 'Modules\FivemUltimate-S5.ps1')
    Invoke-S5FivemUltimate
    Write-S5Log '5s FiveM pack applied (ULTIMATE — safe display)' 'OK'
}

function Invoke-S5CpuIdleFix {
    
    powercfg /setacvalueindex SCHEME_CURRENT SUB_PROCESSOR IDLEDISABLE 0 2>$null | Out-Null
    powercfg /setdcvalueindex SCHEME_CURRENT SUB_PROCESSOR IDLEDISABLE 0 2>$null | Out-Null
    powercfg /setactive SCHEME_CURRENT 2>$null | Out-Null
    Write-S5Log 'CPU idle fix: processor can downclock again (not 100% stuck)' 'OK'
}

function Invoke-S5SummerHouseMouseKeyboard {
    . (Join-Path $script:Root 'Modules\ProcessTrim-S5.ps1') -ErrorAction SilentlyContinue
    Import-S5SummerHouseReg 'M2 MarkC Windows 10 Mouse Fix.reg' | Out-Null
    Import-S5SummerHouseReg 'mouse-keyboard.reg' | Out-Null
    Write-S5Log '5s mouse/keyboard tweaks applied' 'OK'
}

function Invoke-S5LatencyPack { Invoke-S5SummerHouseLatencyPack }
function Invoke-S5SystemPack { Invoke-S5SummerHouseSystemPack }
function Invoke-S5PowerPack { Invoke-S5SummerHousePowerPack }
function Invoke-S5NvidiaSafePack { Invoke-S5SummerHouseNvidiaSafePack }
function Invoke-S5FivemPack { Invoke-S5SummerHouseFivemPack }
function Invoke-S5MouseKeyboardPack { Invoke-S5SummerHouseMouseKeyboard }
