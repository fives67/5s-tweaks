function Invoke-S5NvidiaSafeCleaner {
    $sys = Get-S5SystemProfile
    if ($sys.GpuVendor -notmatch 'NVIDIA') {
        Write-S5Log 'NVIDIA cleaner skipped — not NVIDIA GPU' 'INFO'
        return
    }

    Write-S5Log '=== 5s NVIDIA safe cleaner ===' 'INFO'
    Write-S5Log 'Does NOT remove drivers — use NVCleanstall guide for driver reinstall' 'INFO'

    $paths = @(
        "$env:LOCALAPPDATA\NVIDIA\DXCache",
        "$env:LOCALAPPDATA\NVIDIA\GLCache",
        "$env:LOCALAPPDATA\D3DSCache",
        "$env:PROGRAMDATA\NVIDIA Corporation\NV_Cache",
        "$env:TEMP\NVIDIA"
    )
    foreach ($p in $paths) {
        if (Test-Path $p) {
            Remove-Item $p -Recurse -Force -ErrorAction SilentlyContinue
            Write-S5Log "Cleared: $p" 'OK'
        }
    }

    Invoke-S5Tweak -TweakId '5s-nvidia-safe-pack' -ErrorAction SilentlyContinue | Out-Null
    Stop-Process -Name 'NVDisplay.Container' -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 1

    Write-S5Log 'NVIDIA cache cleared — reboot + open NVIDIA guide for Control Panel settings' 'OK'
}

function Invoke-S5NvidiaCleanInstallGuide {
    Write-S5Log 'NVCleanstall: open Tutorials → NVIDIA clean driver install in 5s Tweaks' 'INFO'
    $guide = Join-Path $script:DataRoot 'nvidia-nvcleanstall-guide.txt'
    if (Test-Path $guide) {
        Get-Content $guide | ForEach-Object { Write-S5Log $_ 'INFO' }
    }
}
