$script:Root = $global:S5Root
$script:DataRoot = $global:S5DataRoot

function Get-S5SystemProfile {
    $cs = Get-CimInstance Win32_ComputerSystem
    $os = Get-CimInstance Win32_OperatingSystem
    $cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
    $gpus = @(Get-CimInstance Win32_VideoController | Where-Object { $_.Name -notmatch 'Microsoft Basic' })
    $battery = Get-CimInstance Win32_Battery -ErrorAction SilentlyContinue
    $chassis = (Get-CimInstance Win32_SystemEnclosure).ChassisTypes

    $isLaptop = ($null -ne $battery) -or ($chassis -contains 8) -or ($chassis -contains 9) -or ($chassis -contains 10) -or ($chassis -contains 14)
    if (-not $isLaptop -and $cs.PCSystemType -eq 2) { $isLaptop = $true }

    $ramGb = [math]::Round($cs.TotalPhysicalMemory / 1GB, 1)
    $gpuName = if ($gpus.Count -gt 0) { ($gpus | Sort-Object AdapterRAM -Descending | Select-Object -First 1).Name } else { 'Unknown GPU' }
    $gpuVendor = 'Generic'
    if ($gpuName -match 'NVIDIA|GeForce|RTX|GTX') { $gpuVendor = 'NVIDIA' }
    elseif ($gpuName -match 'AMD|Radeon') { $gpuVendor = 'AMD' }
    elseif ($gpuName -match 'Intel') { $gpuVendor = 'Intel' }

    $build = [int]$os.BuildNumber
    $win11 = $build -ge 22000
    $displayVersion = ''
    $edition = ''
    $ubr = 0
    try {
        $cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
        $displayVersion = [string]$cv.DisplayVersion
        $edition = [string]$cv.EditionID
        $ubr = [int]$cv.UBR
        $regBuild = [int]$cv.CurrentBuild
        if ($regBuild -gt 0) { $build = $regBuild }
    } catch { }
    if ([string]::IsNullOrWhiteSpace($displayVersion)) {
        if ($build -ge 26200) { $displayVersion = '25H2' }
        elseif ($build -ge 26100) { $displayVersion = '24H2' }
        elseif ($build -ge 22631) { $displayVersion = '23H2' }
    }

    [PSCustomObject]@{
        Hostname     = $env:COMPUTERNAME
        Manufacturer = $cs.Manufacturer
        Model        = $cs.Model
        IsLaptop     = $isLaptop
        FormFactor   = if ($isLaptop) { 'Laptop' } else { 'Desktop' }
        RamGb        = $ramGb
        CpuName      = $cpu.Name.Trim()
        Cores        = $cpu.NumberOfCores
        Threads      = $cpu.NumberOfLogicalProcessors
        GpuName      = $gpuName
        GpuVendor    = $gpuVendor
        OsName       = $os.Caption
        OsBuild          = $build
        DisplayVersion   = $displayVersion
        WindowsEdition   = $edition
        OsUbr            = $ubr
        IsWin11          = $win11
        Recommended     = if ($isLaptop) { 'LaptopPerformance' } else { 'DesktopMaxFPS' }
        PerformanceTier = if ($ramGb -lt 8 -or $cpu.NumberOfCores -le 4) { 'LowEnd' } elseif ($ramGb -ge 16 -and $cpu.NumberOfCores -ge 8) { 'HighEnd' } else { 'Mid' }
        SuggestedProfile = if ($ramGb -lt 8 -or $cpu.NumberOfCores -le 4) { 'LowEndPC' } elseif ($ramGb -ge 16 -and $cpu.NumberOfCores -ge 8) { 'HighEndPC' } else { if ($isLaptop) { 'LaptopPerformance' } else { 'DesktopMaxFPS' } }
        GpuVendor        = $gpuVendor
        SvcHostThresholdKb = (Get-S5SvcHostThreshold -RamGb $ramGb)
        SteamPath        = $null
    }
}

function Get-S5ProcessCount {
  return (Get-Process -ErrorAction SilentlyContinue | Measure-Object).Count
}

function Get-S5SvcHostThreshold {
    param([double]$RamGb)
    $path = Join-Path $script:DataRoot 'svchost-threshold.json'
    $cfg = Get-Content $path -Raw | ConvertFrom-Json
    foreach ($t in $cfg.thresholds) {
        if ($RamGb -ge $t.minGb -and $RamGb -lt $t.maxGb) { return [int]$t.value }
    }
    return 1048576
}
