function Get-S5BackupFiles {
    $dir = Join-Path $script:Root 'Backups'
    if (-not (Test-Path $dir)) { return @() }
    @(
        Get-ChildItem -Path $dir -Filter '*.s5enc' -File -ErrorAction SilentlyContinue
        Get-ChildItem -Path $dir -Filter 'reg_*.json' -File -ErrorAction SilentlyContinue
    ) | Sort-Object LastWriteTime -Descending
}

function Read-S5BackupPayload {
    param([string]$Path)
    if ($Path -like '*.s5enc') {
        return Read-S5EncryptedJson -Path $Path
    }
    return Get-Content $Path -Raw | ConvertFrom-Json
}

function Restore-S5RegistryFromBackup {
    param($Payload)
    if (-not $Payload.Path -or -not $Payload.Name) { return $false }
    $path = [string]$Payload.Path
    if (-not (Test-Path $path)) { New-Item -Path $path -Force | Out-Null }
    $val = $Payload.Value
    $type = 'DWord'
    if ($Payload.Type -match 'String') { $type = 'String' }
    elseif ($Payload.Type -match 'QWord') { $type = 'QWord' }
    elseif ($Payload.Type -match 'Binary') { $type = 'Binary' }
    elseif ($Payload.Type -match 'MultiString') { $type = 'MultiString' }
    Set-ItemProperty -Path $path -Name $Payload.Name -Value $val -Type $type -Force -ErrorAction Stop
    return $true
}

function Get-S5ApplySessionStart {
    $path = Join-Path $script:Root 'Config\apply-session.json'
    if (-not (Test-Path $path)) { return $null }
    try {
        $j = Get-Content $path -Raw | ConvertFrom-Json
        return [datetime]$j.StartedUtc
    } catch { return $null }
}

function Set-S5ApplySessionStart {
    $dir = Join-Path $script:Root 'Config'
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $path = Join-Path $dir 'apply-session.json'
    @{ StartedUtc = (Get-Date).ToUniversalTime().ToString('o') } | ConvertTo-Json | Set-Content -Path $path -Encoding UTF8
}

function Clear-S5ApplySession {
    $path = Join-Path $script:Root 'Config\apply-session.json'
    if (Test-Path $path) { Remove-Item $path -Force -ErrorAction SilentlyContinue }
}

function Invoke-S5RevertSessionBackups {
    $since = Get-S5ApplySessionStart
    if (-not $since) {
        Write-S5Log 'No apply session — reverting latest 80 backups' 'WARN'
        return Invoke-S5RevertBackups -MaxFiles 80
    }
    $files = Get-S5BackupFiles | Where-Object { $_.LastWriteTime.ToUniversalTime() -ge $since.ToUniversalTime() }
    if ($files.Count -eq 0) {
        Write-S5Log 'No backups from this apply session to revert' 'WARN'
        return 0
    }
    $restored = 0
    foreach ($f in $files) {
        try {
            $payload = Read-S5BackupPayload -Path $f.FullName
            if (Restore-S5RegistryFromBackup -Payload $payload) {
                Write-S5Log "Session revert: $($payload.Path)\$($payload.Name)"
                $restored++
            }
        } catch {
            Write-S5Log "Session revert failed $($f.Name): $_" 'WARN'
        }
    }
    Clear-S5ApplySession
    Write-S5Log "Session revert complete — $restored value(s). Reboot recommended." 'OK'
    return $restored
}

function Invoke-S5RevertBackups {
    param(
        [int]$MaxFiles = 200,
        [switch]$LatestOnly
    )
    $files = Get-S5BackupFiles
    if ($files.Count -eq 0) {
        Write-S5Log 'No backup files found in Backups folder.' 'WARN'
        return 0
    }
    if ($LatestOnly) { $files = @($files | Select-Object -First 1) }
    $restored = 0
    $i = 0
    foreach ($f in $files) {
        if ($i -ge $MaxFiles) { break }
        $i++
        try {
            $payload = Read-S5BackupPayload -Path $f.FullName
            if (Restore-S5RegistryFromBackup -Payload $payload) {
                Write-S5Log "Reverted: $($payload.Path)\$($payload.Name) from $($f.Name)"
                $restored++
            }
        } catch {
            Write-S5Log "Revert failed $($f.Name): $_" 'WARN'
        }
    }
    Write-S5Log "Revert complete. $restored value(s) restored. Reboot if services were changed." 'OK'
    return $restored
}

function Invoke-S5RevertAllBackups {
    param([int]$MaxFiles = 0)
    $files = Get-S5BackupFiles
    if ($files.Count -eq 0) {
        Write-S5Log 'No backup files found — nothing to revert.' 'WARN'
        Clear-S5ApplySession
        return 0
    }
    $restored = 0
    $i = 0
    foreach ($f in $files) {
        if ($MaxFiles -gt 0 -and $i -ge $MaxFiles) { break }
        $i++
        try {
            $payload = Read-S5BackupPayload -Path $f.FullName
            if (Restore-S5RegistryFromBackup -Payload $payload) {
                Write-S5Log "Revert all: $($payload.Path)\$($payload.Name)"
                $restored++
            }
        } catch {
            Write-S5Log "Revert all failed $($f.Name): $_" 'WARN'
        }
    }
    Clear-S5ApplySession
    Write-S5Log "Revert ALL complete — $restored value(s). Reboot strongly recommended." 'OK'
    return $restored
}

function Invoke-S5ListBackups {
    Get-S5BackupFiles | ForEach-Object {
        [PSCustomObject]@{
            Name = $_.Name
            When = $_.LastWriteTime
            Size = $_.Length
        }
    }
}
