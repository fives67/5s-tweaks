if ($global:S5Root) {
    $script:Root = $global:S5Root
    $script:DataRoot = $global:S5DataRoot
} elseif (-not $script:Root) {
    $script:Root = if ($PSScriptRoot) { Split-Path $PSScriptRoot -Parent } else { (Get-Location).Path }
    $script:DataRoot = Join-Path $script:Root 'Data'
}

function Get-S5VersionDisplay {
    $path = Join-Path $script:Root 'version.json'
    if (-not (Test-Path $path)) { return 'v1.1' }
    $v = Get-Content $path -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($v.semver) { return "v$($v.semver.major).$($v.semver.minor)" }
    if ($v.version -match '^(\d+\.\d+)') { return "v$($Matches[1])" }
    return "v$($v.version)"
}

function Get-S5CatalogPath {
    Join-Path $script:DataRoot 'tweaks-catalog.json'
}

function Get-S5KeepConfig {
    $path = Join-Path $script:DataRoot 'apps-keep-list.json'
    if (-not (Test-Path $path)) { return $null }
    Get-Content $path -Raw | ConvertFrom-Json
}

function Get-S5KeepTokens {
    $cfg = Get-S5KeepConfig
    if (-not $cfg) { return @('Discord', 'Cursor', 'brave', 'Steam', 'GTA5', 'FiveM') }
    $list = @()
    if ($cfg.processNames) { $list += @($cfg.processNames) }
    if ($cfg.startupRunKeys) { $list += @($cfg.startupRunKeys) }
    $list | Select-Object -Unique
}

function Test-S5KeepProcess {
    param([string]$Name)
    if ([string]::IsNullOrWhiteSpace($Name)) { return $false }
    foreach ($k in (Get-S5KeepTokens)) {
        if ($Name -like "$k*") { return $true }
    }
    $cfg = Get-S5KeepConfig
    if ($cfg.neverUninstallPatterns) {
        foreach ($p in @($cfg.neverUninstallPatterns)) {
            if ($Name -like $p) { return $true }
        }
    }
    return $false
}

function Test-S5KeepPackage {
    param([string]$PackageName)
    if (Test-S5KeepProcess -Name $PackageName) { return $true }
    $cfg = Get-S5KeepConfig
    if ($cfg.packagePatterns) {
        foreach ($p in @($cfg.packagePatterns)) {
            if ($PackageName -like $p) { return $true }
        }
    }
    if ($cfg.neverUninstallPatterns) {
        foreach ($p in @($cfg.neverUninstallPatterns)) {
            if ($PackageName -like $p) { return $true }
        }
    }
    return $false
}

function Test-S5SafeToUninstallProgram {
    param([string]$DisplayName)
    if ([string]::IsNullOrWhiteSpace($DisplayName)) { return $false }
    if (Test-S5KeepProcess -Name $DisplayName) { return $false }
    if (Test-S5KeepPackage -PackageName $DisplayName) { return $false }
    if ($DisplayName -match 'Xbox|Gaming App|Game Bar') { return $true }

    $block = @(
        'NVIDIA', 'GeForce', 'AMD', 'Radeon', 'Intel', 'Realtek', 'Discord', 'Cursor', 'Brave',
        'Steam', 'FiveM', 'GTA', 'Rockstar', 'Social Club', 'Epic Games', 'Riot', 'Valorant',
        'OpenAI', 'ChatGPT', 'Claude', 'Ollama', 'Perplexity',
        'Python', 'Visual C', 'DirectX', '.NET', 'Driver', 'Logitech', 'Razer', 'OBS',
        'Redistributable', 'Runtime', 'CitizenFX', 'Fortnite', 'League'
    )
    foreach ($b in $block) {
        if ($DisplayName -match [regex]::Escape($b)) { return $false }
    }
    return $true
}
