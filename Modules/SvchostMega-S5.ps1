function Get-S5SvcHostThresholdMega {
    param([double]$RamGb)
    $path = Join-Path $script:DataRoot 'svchost-threshold.json'
    $base = 33554432
    if (Test-Path $path) {
        $doc = Get-Content $path -Raw | ConvertFrom-Json
        foreach ($t in $doc.thresholds) {
            if ($RamGb -ge $t.minGb -and $RamGb -lt $t.maxGb) { $base = [int]$t.value; break }
        }
    }
    
    [int]($base * 4)
}

function Get-S5SvcHostThresholdExtreme {
    param([double]$RamGb)
    $mega = Get-S5SvcHostThresholdMega -RamGb $RamGb
    
    [Math]::Min(536870912, [int]($mega * 1.75))
}

function Invoke-S5SvcHostMegaSplit {
    param([double]$RamGb)
    $val = Get-S5SvcHostThresholdMega -RamGb $RamGb
    $paths = @(
        'HKLM:\SYSTEM\CurrentControlSet\Control',
        'HKLM:\SYSTEM\ControlSet001\Control'
    )
    foreach ($p in $paths) {
        if (-not (Test-Path $p)) { continue }
        Set-S5Reg -Path $p -Name 'SvcHostSplitThresholdInKB' -Value $val -Type DWord -Backup -ErrorAction SilentlyContinue
    }
  
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Svchost' -Name 'EnableSvchostMitigationPolicy' -Value 0 -Backup -ErrorAction SilentlyContinue
    $gb = [math]::Round($val / 1MB, 0)
    Write-S5Log "5s SvcHost MEGA: threshold ${gb} GB equiv — merges many services into fewer svchost.exe" 'OK'
    Write-S5Log 'REBOOT REQUIRED — biggest single drop for process count (-30 to -80 typical)' 'WARN'
}

function Get-S5SvcHostThresholdUltra {
    param([double]$RamGb)
    [Math]::Min(1073741824, [int](Get-S5SvcHostThresholdExtreme -RamGb $RamGb) * 1.25)
}

function Get-S5SvcHostThresholdOmega {
    param([double]$RamGb)
    [Math]::Min(2147483647, [int](Get-S5SvcHostThresholdUltra -RamGb $RamGb) * 1.2)
}

function Invoke-S5SvcHostOmegaSplit {
    param([double]$RamGb)
    $val = Get-S5SvcHostThresholdOmega -RamGb $RamGb
    $paths = @(
        'HKLM:\SYSTEM\CurrentControlSet\Control',
        'HKLM:\SYSTEM\ControlSet001\Control'
    )
    foreach ($p in $paths) {
        if (-not (Test-Path $p)) { continue }
        Set-S5Reg -Path $p -Name 'SvcHostSplitThresholdInKB' -Value $val -Type DWord -Backup -ErrorAction SilentlyContinue
    }
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Svchost' -Name 'EnableSvchostMitigationPolicy' -Value 0 -Backup -ErrorAction SilentlyContinue
    $gb = [math]::Round($val / 1MB, 0)
    Write-S5Log "5s SvcHost OMEGA: threshold ${gb} MB — fewest svchost instances (reboot required)" 'WARN'
}

function Invoke-S5SvcHostUltraSplit {
    param([double]$RamGb)
    $val = Get-S5SvcHostThresholdUltra -RamGb $RamGb
    $paths = @(
        'HKLM:\SYSTEM\CurrentControlSet\Control',
        'HKLM:\SYSTEM\ControlSet001\Control'
    )
    foreach ($p in $paths) {
        if (-not (Test-Path $p)) { continue }
        Set-S5Reg -Path $p -Name 'SvcHostSplitThresholdInKB' -Value $val -Type DWord -Backup -ErrorAction SilentlyContinue
    }
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Svchost' -Name 'EnableSvchostMitigationPolicy' -Value 0 -Backup -ErrorAction SilentlyContinue
    $gb = [math]::Round($val / 1MB, 0)
    Write-S5Log "5s SvcHost ULTRA: threshold ${gb} MB — maximum merge (reboot required)" 'WARN'
}

function Invoke-S5SvcHostExtremeSplit {
    param([double]$RamGb)
    $val = Get-S5SvcHostThresholdExtreme -RamGb $RamGb
    $paths = @(
        'HKLM:\SYSTEM\CurrentControlSet\Control',
        'HKLM:\SYSTEM\ControlSet001\Control'
    )
    foreach ($p in $paths) {
        if (-not (Test-Path $p)) { continue }
        Set-S5Reg -Path $p -Name 'SvcHostSplitThresholdInKB' -Value $val -Type DWord -Backup -ErrorAction SilentlyContinue
    }
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Svchost' -Name 'EnableSvchostMitigationPolicy' -Value 0 -Backup -ErrorAction SilentlyContinue
    $gb = [math]::Round($val / 1MB, 0)
    Write-S5Log "5s SvcHost EXTREME: threshold ${gb} MB — fewest svchost.exe after reboot" 'WARN'
}

function Invoke-S5DisableBackgroundAppsGlobal {
    Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications' -Name 'GlobalUserDisabled' -Value 1 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search' -Name 'BackgroundAppGlobalToggle' -Value 0 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy' -Name 'LetAppsRunInBackground' -Value 2 -Backup -ErrorAction SilentlyContinue
    Write-S5Log '5s: background apps blocked globally (your keep-list apps still run when you open them)' 'OK'
}
