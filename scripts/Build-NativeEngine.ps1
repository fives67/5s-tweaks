$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$src = Join-Path $root 'native\5s-engine\main.c'
$outDir = Join-Path $root 'Tools'
$exe = Join-Path $outDir '5s-engine.exe'
New-Item -ItemType Directory -Path $outDir -Force | Out-Null

$built = $false

$cl = Get-Command cl.exe -ErrorAction SilentlyContinue
if (-not $cl) {
    $vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
    if (Test-Path $vswhere) {
        $vsPath = & $vswhere -latest -property installationPath
        $vcvars = Join-Path $vsPath 'VC\Auxiliary\Build\vcvars64.bat'
        if (Test-Path $vcvars) {
            $bat = Join-Path $env:TEMP '5s-build-engine.cmd'
            @"
call "$vcvars" >nul
cl /nologo /O2 /W3 "$src" /Fe:"$exe" /link /SUBSYSTEM:CONSOLE
"@ | Set-Content $bat -Encoding ASCII
            cmd /c $bat 2>&1 | Out-Host
            if (Test-Path $exe) { $built = $true }
        }
    }
}

if (-not $built) {
    $gcc = Get-Command gcc.exe -ErrorAction SilentlyContinue
    if ($gcc) {
        & gcc.exe -O2 -o $exe $src
        if ($LASTEXITCODE -eq 0 -and (Test-Path $exe)) { $built = $true }
    }
}

if (-not $built) {
    Write-Warning 'Could not compile 5s-engine.exe - install VS Build Tools or MinGW. PowerShell fallback will run.'
    exit 0
}

$len = (Get-Item $exe).Length
Write-Host ('Built {0} - {1} bytes' -f $exe, $len) -ForegroundColor Green
