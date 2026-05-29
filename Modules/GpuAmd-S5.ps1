$script:Root = $global:S5Root

function Get-S5GpuClassPaths {
    $base = 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}'
    Get-ChildItem -Path $base -ErrorAction SilentlyContinue |
        Where-Object { $_.PSChildName -match '^\d{4}$' } |
        ForEach-Object { $_.PSPath }
}

function Set-S5GpuRegHex {
    param([string]$Path, [string]$Name, [byte[]]$Bytes)
    if (-not (Test-Path $Path)) { return $false }
    try {
        Set-ItemProperty -LiteralPath $Path -Name $Name -Value $Bytes -Type Binary -Force -ErrorAction Stop
        return $true
    } catch { return $false }
}

function Set-S5GpuRegDword {
    param([string]$Path, [string]$Name, [int]$Value)
    if (-not (Test-Path $Path)) { return $false }
    try {
        Set-ItemProperty -LiteralPath $Path -Name $Name -Value $Value -Type DWord -Force -ErrorAction Stop
        return $true
    } catch { return $false }
}

function Invoke-S5GpuAmdTweaks {
    Write-S5Log '=== AMD GPU tweaks (registry) ===' 'WARN'
    $ok = 0
    foreach ($gpuPath in Get-S5GpuClassPaths) {
        $umd = Join-Path $gpuPath 'UMD'
        if (-not (Test-Path $umd)) {
            New-Item -Path $umd -Force -ErrorAction SilentlyContinue | Out-Null
        }
        
        if (Set-S5GpuRegHex -Path $umd -Name 'Tessellation_OPTION' -Bytes @(0x32, 0x00)) { $ok++ }
        if (Set-S5GpuRegHex -Path $umd -Name 'Tessellation' -Bytes @(0x31, 0x00)) { $ok++ }
        if (Set-S5GpuRegHex -Path $umd -Name 'TFQ' -Bytes @(0x32, 0x00)) { $ok++ }
        
        if (Set-S5GpuRegDword -Path $gpuPath -Name 'EnableUlps' -Value 0) { $ok++ }
    }
    if ($ok -eq 0) {
        Write-S5Log 'No AMD GPU class keys found — open AMD guide and set Adrenalin manually' 'WARN'
    } else {
        Write-S5Log "AMD GPU registry: $ok values set. Reboot if FPS acts odd." 'OK'
    }
}
