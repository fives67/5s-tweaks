$script:DataRoot = $global:S5DataRoot

function Test-S5StartMenuKeep {
    param([string]$Name)
    if ([string]::IsNullOrWhiteSpace($Name)) { return $false }
    $keep = @(
        'Steam', 'Rockstar', 'GTA', 'FiveM', 'CitizenFX', 'Brave', 'Discord', 'Cursor',
        'Epic', 'NVIDIA', 'GeForce', 'AMD', 'Radeon', 'OBS', 'Spotify', 'Parsec',
        'Riot', 'Valorant', 'League', 'Fortnite', 'Visual Studio', 'Python', 'Node'
    )
    foreach ($k in $keep) {
        if ($Name -like "*$k*") { return $true }
    }
    $json = Join-Path $script:DataRoot 'apps-keep-list.json'
    if (Test-Path $json) {
        try {
            $doc = Get-Content $json -Raw | ConvertFrom-Json
            foreach ($pat in @($doc.neverUninstallPatterns)) {
                $wild = [string]$pat -replace '\*', ''
                if ($wild -and $Name -like "*$wild*") { return $true }
            }
        } catch { }
    }
    return $false
}

function Remove-S5EmptyDirectories {
    param([string]$Root, [int]$MaxDepth = 6, [int]$Depth = 0)
    if ($Depth -gt $MaxDepth -or -not (Test-Path $Root)) { return 0 }
    $removed = 0
    Get-ChildItem $Root -Directory -Force -ErrorAction SilentlyContinue | ForEach-Object {
        $removed += Remove-S5EmptyDirectories -Root $_.FullName -MaxDepth $MaxDepth -Depth ($Depth + 1)
    }
    $items = @(Get-ChildItem $Root -Force -ErrorAction SilentlyContinue)
    if ($items.Count -eq 0) {
        try {
            Remove-Item $Root -Force -ErrorAction Stop
            $removed++
            Write-S5Log "Removed empty folder: $Root" 'OK'
        } catch { }
    }
    return $removed
}

function Invoke-S5StartMenuAnnihilator {
    Write-S5Log '=== START MENU ANNIHILATOR (ProgramData + user Programs) ===' 'WARN'
    $cfgPath = Join-Path $script:DataRoot 'start-menu-remove.json'
    $folderPatterns = @('*XAMPP*', '*WinSCP*', '*OpenVPN*', 'Microsoft*', 'Xbox*', '*Edge*')
    $filePatterns = @('*XAMPP*', '*WinSCP*', '*OpenVPN*', '*Microsoft*', '*Edge*', '*Xbox*')
    $exactFolders = @('Microsoft Office', 'Microsoft Edge', 'Xbox', 'Windows Accessories')
    if (Test-Path $cfgPath) {
        try {
            $cfg = Get-Content $cfgPath -Raw | ConvertFrom-Json
            if ($cfg.folderNamePatterns) { $folderPatterns = @($cfg.folderNamePatterns) }
            if ($cfg.fileNamePatterns) { $filePatterns = @($cfg.fileNamePatterns) }
            if ($cfg.exactFolders) { $exactFolders = @($cfg.exactFolders) }
        } catch { }
    }

    $roots = @(
        [Environment]::GetFolderPath('CommonPrograms'),
        [Environment]::GetFolderPath('Programs'),
        (Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs')
    ) | Select-Object -Unique

    $removed = 0
    foreach ($root in $roots) {
        if (-not (Test-Path $root)) { continue }
        foreach ($dir in Get-ChildItem $root -Directory -Force -ErrorAction SilentlyContinue) {
            if (Test-S5StartMenuKeep -Name $dir.Name) { continue }
            $hit = $false
            foreach ($ex in $exactFolders) {
                if ($dir.Name -eq $ex) { $hit = $true; break }
            }
            if (-not $hit) {
                foreach ($pat in $folderPatterns) {
                    if ($dir.Name -like $pat) { $hit = $true; break }
                }
            }
            if (-not $hit) { continue }
            try {
                Remove-Item $dir.FullName -Recurse -Force -ErrorAction Stop
                $removed++
                Write-S5Log "Start Menu folder removed: $($dir.FullName)" 'OK'
            } catch {
                Write-S5Log "Start Menu folder locked: $($dir.Name)" 'WARN'
            }
        }
        foreach ($lnk in Get-ChildItem $root -Recurse -File -Filter '*.lnk' -ErrorAction SilentlyContinue) {
            if (Test-S5StartMenuKeep -Name $lnk.Name) { continue }
            $hit = $false
            foreach ($pat in $filePatterns) {
                if ($lnk.Name -like $pat) { $hit = $true; break }
            }
            if (-not $hit) { continue }
            try {
                Remove-Item $lnk.FullName -Force -ErrorAction Stop
                $removed++
            } catch { }
        }
        $removed += Remove-S5EmptyDirectories -Root $root
    }
    Write-S5Log "Start Menu annihilator: $removed items/folders removed" 'OK'
}
