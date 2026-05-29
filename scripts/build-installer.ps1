$ErrorActionPreference = 'Stop'
$repo = Split-Path $PSScriptRoot -Parent
& (Join-Path $PSScriptRoot 'build-portable.ps1')

$iss = Join-Path $repo 'installer\5sTweaks.iss'
$iscc = @(
    "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe",
    "$env:ProgramFiles\Inno Setup 6\ISCC.exe",
    'C:\Program Files (x86)\Inno Setup 6\ISCC.exe'
) | Where-Object { Test-Path $_ } | Select-Object -First 1

if (-not $iscc) {
    Write-Host "Inno Setup not found. Install from https://jrsoftware.org/isinfo.php" -ForegroundColor Yellow
    Write-Host "Then run: `"C:\Program Files (x86)\Inno Setup 6\ISCC.exe`" `"$iss`"" -ForegroundColor Yellow
    exit 0
}

Write-Host "[5s Tweaks] Compiling installer..." -ForegroundColor Cyan
& $iscc $iss
$setup = Join-Path $repo 'dist\5sTweaks-Setup-1.1.0.exe'
if (Test-Path $setup) {
    Write-Host "Installer: $setup" -ForegroundColor Green
}
