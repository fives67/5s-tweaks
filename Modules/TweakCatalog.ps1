$script:Root = $global:S5Root
$script:DataRoot = $global:S5DataRoot

function Get-S5TweakCatalog {
    param([string]$CatalogPath)
    if (-not $CatalogPath) {
        $CatalogPath = Join-Path $script:DataRoot 'tweaks-catalog.json'
    }
    $raw = Get-Content $CatalogPath -Raw -Encoding UTF8 | ConvertFrom-Json
    $list = @()
    $allTweaks = @($raw.tweaks)
    $extraPath = Join-Path $script:DataRoot 'tweaks-catalog-extra.json'
    if (Test-Path $extraPath) {
        $extra = Get-Content $extraPath -Raw -Encoding UTF8 | ConvertFrom-Json
        $allTweaks += @($extra.tweaks)
    }
    Get-ChildItem -Path $script:DataRoot -Filter 'tweaks-catalog-v*.json' -ErrorAction SilentlyContinue |
        Sort-Object Name |
        ForEach-Object {
            $chunk = Get-Content $_.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
            if ($chunk.tweaks) { $allTweaks += @($chunk.tweaks) }
        }
    
    $byId = @{}
    foreach ($t in $allTweaks) { $byId[$t.id] = $t }
    $allTweaks = @($byId.Values)
    foreach ($t in $allTweaks) {
        $risk = [string]$t.risk
        switch ($risk.ToLowerInvariant()) {
            'low' { $t.risk = 'Safe' }
            'medium' { $t.risk = 'Moderate' }
            'high' { $t.risk = 'Advanced' }
        }
        $rebootIds = @(
            'vbs-disable', 'memory-integrity-disable', 'services-safe-tier', 'services-aggressive-tier',
            'service-sysmain-disable', 'advanced-disable-search-indexing', 'advanced-disable-fast-startup',
            'gpu-disable-mpo', 'background-trim-moderate', 'advanced-disable-hibernation',
            'mmcss-system-responsiveness-zero', 'advanced-disable-xbox-services', 'disable-dynamic-ticking'
        )
        if ($t.id -in $rebootIds) { $t | Add-Member -NotePropertyName requiresReboot -NotePropertyValue $true -Force }
        if ($t.id -eq '5s-amd-gpu-tweaks-pack') { $t | Add-Member -NotePropertyName requiresReboot -NotePropertyValue $true -Force }
        $list += $t
    }
    return $list
}

function Get-S5TweaksForSystem {
    param(
        $Catalog,
        [object]$Profile
    )
    $list = @($Catalog)
    if ($Profile.IsLaptop) {
        $list = $list | Where-Object { $_.laptop -ne $false }
    } else {
        $list = $list | Where-Object { $_.desktop -ne $false }
    }
    return $list
}

function Get-S5ProfileTweakIds {
    param(
        $Catalog,
        [string]$ProfileName,
        [object]$SystemProfile
    )
    $filtered = Get-S5TweaksForSystem -Catalog $Catalog -Profile $SystemProfile
    $prop = switch ($ProfileName) {
        'DesktopMaxFPS' { 'DesktopMaxFPS' }
        'LaptopPerformance' { 'LaptopPerformance' }
        'LaptopQuiet' { 'LaptopQuiet' }
        'CompetitiveNetwork' { 'CompetitiveNetwork' }
        'Insane' { 'Insane' }
        'Streamer' { 'Streamer' }
        'Competitive' { 'Competitive' }
        'MinimalWindows' { 'MinimalWindows' }
        'MaxDebloat' { 'MaxDebloat' }
        default { $null }
    }
    if (-not $prop) { return @() }
    $ids = @()
    foreach ($t in $filtered) {
        if ($t.profiles.$prop -eq $true) { $ids += $t.id }
    }
    if ($ProfileName -eq 'Competitive') {
        foreach ($t in $filtered) {
            if ($t.profiles.CompetitiveNetwork -eq $true -and $t.id -notin $ids) { $ids += $t.id }
        }
    }
    return @($ids | Select-Object -Unique)
}

function Get-S5Categories {
    param($Catalog)
    @($Catalog | ForEach-Object { $_.category } | Sort-Object -Unique)
}

function Get-S5TweakById {
    param($Catalog, [string]$Id)
    $Catalog | Where-Object { $_.id -eq $Id } | Select-Object -First 1
}

function Get-S5GamePresetIds {
    param([string]$GameName)
    $path = Join-Path $script:DataRoot 'game-presets.json'
    if (-not (Test-Path $path)) { return @() }
    $cfg = Get-Content $path -Raw -Encoding UTF8 | ConvertFrom-Json
    $entry = $cfg.presets | Where-Object { $_.name -eq $GameName } | Select-Object -First 1
    if ($entry) { return @($entry.tweakIds) }
    return @()
}

function Get-S5ProfileTweakIdsExtended {
    param(
        $Catalog,
        [string]$ProfileName,
        [object]$SystemProfile
    )
    switch ($ProfileName) {
        'LowEndPC' {
            $base = Get-S5ProfileTweakIds -Catalog $Catalog -ProfileName 'LaptopPerformance' -SystemProfile $SystemProfile
            $extra = @($Catalog | Where-Object {
                $_.risk -eq 'Safe' -and ($_.category -in @('Debloat', 'Gaming', 'Power', 'Privacy')) -and
                $_.id -match 'game-dvr|game-mode|visual|telemetry|debloat-kill|background-trim-safe|disable-background'
            } | ForEach-Object { $_.id })
            return @($base + $extra | Select-Object -Unique)
        }
        'HighEndPC' {
            $base = Get-S5ProfileTweakIds -Catalog $Catalog -ProfileName 'DesktopMaxFPS' -SystemProfile $SystemProfile
            $extra = @($Catalog | Where-Object {
                $_.profiles.DesktopMaxFPS -eq $true -or $_.profiles.CompetitiveNetwork -eq $true
            } | ForEach-Object { $_.id })
            return @($base + $extra | Select-Object -Unique)
        }
        default {
            return @(Get-S5ProfileTweakIds -Catalog $Catalog -ProfileName $ProfileName -SystemProfile $SystemProfile)
        }
    }
}
