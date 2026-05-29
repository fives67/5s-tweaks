$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$dist = Join-Path $root 'dist'
$out = Join-Path $root 'releases'
New-Item -ItemType Directory -Path $out -Force | Out-Null

foreach ($name in @('5sTweaks-Portable.exe', '5sTweaks-Setup.exe', 'LICENSE')) {
    $src = Join-Path $dist $name
    if (Test-Path $src) {
        Copy-Item $src (Join-Path $out $name) -Force
        Write-Host "Copied $name"
    } else {
        Write-Warning "Missing $src - run Publish-All.ps1 first"
    }
}

$ver = (Get-Content (Join-Path $root 'version.json') -Raw | ConvertFrom-Json).version
Set-Content (Join-Path $out 'VERSION.txt') -Value $ver
Write-Host ('Done. Upload releases/ to GitHub Releases as tag v' + $ver)
