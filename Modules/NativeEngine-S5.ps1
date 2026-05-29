$script:Root = $global:S5Root

function Get-S5NativeEnginePath {
    if ($global:S5NativeEngine -and (Test-Path $global:S5NativeEngine)) { return $global:S5NativeEngine }
    foreach ($p in @(
        (Join-Path $script:Root 'Tools\5s-engine.exe'),
        (Join-Path $script:Root '5s-engine.exe'),
        (Join-Path $script:Root 'Assets\5s-engine.exe')
    )) {
        if (Test-Path $p) { return $p }
    }
    return $null
}

function Invoke-S5NativeEngine {
    param(
        [ValidateSet('hyperion', 'full', 'tcp', 'count', 'annihilate', 'omega')]
        [string]$Mode = 'hyperion',
        [int]$Passes = 12
    )
    $exe = Get-S5NativeEnginePath
    if (-not $exe) {
        Write-S5Log 'Native C engine not found — PowerShell HYPERION only' 'WARN'
        return $null
    }

    $flag = switch ($Mode) {
        'full' { '--full' }
        'annihilate' { '--annihilate' }
        'omega' { '--omega' }
        'tcp' { '--tcp' }
        'count' { '--count' }
        default { '--hyperion' }
    }

    Write-S5Log "=== Native C OMEGA: $exe $flag passes=$Passes ===" 'WARN'
    try {
        $out = & $exe $flag "--passes=$Passes" 2>&1 | Out-String
        $out = $out.Trim()
        if ($out -match '\{.*\}') {
            $json = $Matches[0] | ConvertFrom-Json
            if ($json.before -and $json.after) {
                $extra = if ($json.trimmed) { " trimmed $($json.trimmed)" } else { '' }
                Write-S5Log "Native: $($json.before) -> $($json.after) killed $($json.killed)$extra" 'OK'
            }
            return $json
        }
        Write-S5Log "Native: $out" 'WARN'
    } catch {
        Write-S5Log "Native: $_" 'WARN'
    }
    return $null
}

function Invoke-S5NativeEngineHyperion { param([int]$Passes = 10) Invoke-S5NativeEngine -Mode hyperion -Passes $Passes }
function Invoke-S5NativeEngineFull { param([int]$Passes = 14) Invoke-S5NativeEngine -Mode annihilate -Passes $Passes }
function Invoke-S5NativeEngineAnnihilate { param([int]$Passes = 18) Invoke-S5NativeEngine -Mode annihilate -Passes $Passes }
function Invoke-S5NativeEngineOmega { param([int]$Passes = 20) Invoke-S5NativeEngine -Mode omega -Passes $Passes }
