$script:Root = $global:S5Root

function Get-S5PrimaryNvidiaGpu {
    Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -match 'NVIDIA' } |
        Sort-Object { [uint64]($_.AdapterRAM) } -Descending |
        Select-Object -First 1
}

function Invoke-S5NvidiaDriverCheck {
    $gpu = Get-S5PrimaryNvidiaGpu
    if (-not $gpu) {
        Write-S5Log 'No NVIDIA GPU on this PC — skip' 'WARN'
        return
    }
    $ver = $gpu.DriverVersion
    if ($ver -and $ver.Length -ge 8) {
        $ver = "$($ver.Substring(0,4)).$($ver.Substring(4,2)).$($ver.Substring(6))"
    }
    Write-S5Log "This PC: $($gpu.Name) | Driver $ver" 'INFO'
    Invoke-S5NvidiaDriverUpgrade
}

function Invoke-S5NvidiaDriverUpgrade {
    $gpu = Get-S5PrimaryNvidiaGpu
    if (-not $gpu) {
        Write-S5Log 'No NVIDIA GPU detected' 'WARN'
        return
    }
    Write-S5Log "Driver upgrade for: $($gpu.Name)" 'OK'

    $nvExe = @(
        (Join-Path $script:Root 'Assets\Tools\NVCleanstall_1.16.0.exe'),
        (Join-Path $script:Root 'Tools\NVCleanstall_1.16.0.exe')
    ) | Where-Object { Test-Path $_ } | Select-Object -First 1

    if ($nvExe) {
        Write-S5Log "Launching NVCleanstall — pick product matching: $($gpu.Name)" 'OK'
        Start-Process $nvExe
        $guide = Join-Path $script:Root 'Data\nvidia-nvcleanstall-guide.txt'
        if (Test-Path $guide) {
            Write-S5Log 'See Tutorials → NVIDIA clean install for step-by-step' 'INFO'
        }
    } else {
        Write-S5Log 'NVCleanstall missing — opening NVIDIA download page' 'WARN'
        Start-Process 'https://www.nvidia.com/Download/index.aspx'
    }

    $winget = Get-Command winget -ErrorAction SilentlyContinue
    if ($winget) {
        Write-S5Log 'Optional: winget upgrade NVIDIA display driver if listed' 'INFO'
    }
}

function Get-S5NvidiaControlPanelGuide {
    $gpu = Get-S5PrimaryNvidiaGpu
    $card = if ($gpu) { $gpu.Name } else { 'your NVIDIA GPU' }
    @"
NVIDIA Control Panel → Manage 3D settings → Global Settings
FOR THIS PC: $card
────────────────────────────────────────────────────────
• Low Latency Mode: On (test Ultra in-game)
• Power management: Prefer maximum performance
• Threaded optimization: On (test Off if stutter)
• Vertical sync: Off
• Max Frame Rate: Off
• G-Sync: OFF (competitive)
• OpenGL rendering GPU: Select $card (not Auto)
• Texture filtering Quality: High performance
• Anisotropic / Antialiasing: Off

5s applies safe registry — set the rest once after driver install.
"@
}
