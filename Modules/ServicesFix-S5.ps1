function Invoke-S5RunUpdatedServicesBat {
    Write-S5Log 'WARNING: This RE-ENABLES SysMain, DiagTrack, etc. — RAISES process count and fan noise.' 'WARN'
    Write-S5Log 'Only use if you broke Windows. For LOW processes use REAL OPTI, not this.' 'WARN'
    $bat = Join-Path $script:Root 'Assets\Scripts\Updated_Services.bat'
    if (-not (Test-Path $bat)) {
        $bat = Join-Path $script:Root '..\Assets\Scripts\Updated_Services.bat'
    }
    if (Test-Path $bat) {
        Write-S5Log 'Running Updated_Services.bat (enable SysMain, Dnscache, DiagTrack, etc.)' 'WARN'
        Start-Process -FilePath 'cmd.exe' -ArgumentList '/c', "`"$bat`"" -Wait -NoNewWindow -ErrorAction SilentlyContinue
        Write-S5Log 'Updated services script finished — reboot if prompted' 'OK'
        return
    }
    Invoke-S5EnableUpdatedServicesInline
}

function Invoke-S5EnableUpdatedServicesInline {
    Write-S5Log 'Enabling services (inline — Updated_Services equivalent)' 'INFO'
    foreach ($svc in @('SysMain', 'Dnscache', 'DiagTrack', 'PcaSvc', 'DPS', 'EventLog')) {
        $path = "HKLM:\SYSTEM\CurrentControlSet\Services\$svc"
        if (Test-Path $path) {
            Set-ItemProperty -Path $path -Name 'Start' -Value 2 -Type DWord -Force -ErrorAction SilentlyContinue
            Start-Service -Name $svc -ErrorAction SilentlyContinue
            Write-S5Log "Enabled: $svc" 'OK'
        }
    }
    Write-S5Log 'Explorer is a shell process — not started as a service' 'INFO'
    Write-S5Log 'Services restore complete' 'OK'
}

function Invoke-S5EnableSysMainOnly {
    $path = 'HKLM:\SYSTEM\CurrentControlSet\Services\SysMain'
    if (Test-Path $path) {
        Set-ItemProperty -Path $path -Name 'Start' -Value 2 -Type DWord -Force -ErrorAction SilentlyContinue
        Start-Service -Name 'SysMain' -ErrorAction SilentlyContinue
        Write-S5Log 'SysMain (Superfetch) enabled — auto start' 'OK'
    } else {
        Write-S5Log 'SysMain service not found on this Windows build' 'WARN'
    }
}

function Invoke-S5DisableSysMain {
    Disable-S5Service -Name 'SysMain'
    Write-S5Log 'SysMain disabled (gaming/low process profile)' 'OK'
}
