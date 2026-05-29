$ErrorActionPreference = 'Stop'
$repo = Split-Path $PSScriptRoot -Parent

$proj = Join-Path $repo '5sTweaksApp\5sTweaks\5sTweaks.csproj'
$out = Join-Path $repo 'dist\5sTweaks-Portable'

if (-not (Test-Path $proj)) { throw "Project not found: $proj" }

if (Test-Path $out) {
    Write-Host "[5s Tweaks] Cleaning $out (skip locked files)" -ForegroundColor DarkGray
    Get-ChildItem $out -Force | ForEach-Object {
        try { Remove-Item $_.FullName -Recurse -Force -ErrorAction Stop }
        catch { Write-Host "  Skipped locked: $($_.Name)" -ForegroundColor DarkYellow }
    }
}

$iconScript = Join-Path $repo 'scripts\Generate-5sIcon.ps1'
if (Test-Path $iconScript) {
    Write-Host "[5s Tweaks] Generating app icon" -ForegroundColor Cyan
    & $iconScript
}

Write-Host "[5s Tweaks] Publishing portable to $out" -ForegroundColor Cyan
dotnet publish $proj -c Release -r win-x64 --self-contained true `
    -p:PublishSingleFile=false `
    -p:SelfContained=true `
    -o $out

foreach ($dir in @('Data', 'Modules')) {
    $src = Join-Path $repo $dir
    $dst = Join-Path $out $dir
    if (-not (Test-Path $src)) { throw "Missing source folder: $src" }
    Copy-Item $src $dst -Recurse -Force
}

$shRegs = Join-Path $repo 'Data\SummerHouse\Regs'
$shSrc = 'c:\Users\fives\Downloads\SummerHouseOptiUpdate\SummerHouseOptiUpdate'
if (-not (Test-Path $shRegs) -and (Test-Path $shSrc)) {
    New-Item -ItemType Directory -Path $shRegs -Force | Out-Null
    Get-ChildItem $shSrc -Recurse -Filter '*.reg' | ForEach-Object {
        Copy-Item $_.FullName (Join-Path $shRegs $_.Name) -Force
    }
    Write-Host '[5s Tweaks] Copied SummerHouse .reg files into Data\SummerHouse\Regs' -ForegroundColor Cyan
}

Copy-Item (Join-Path $repo 'version.json') (Join-Path $out 'version.json') -Force
Copy-Item (Join-Path $repo 'LICENSE') (Join-Path $out 'LICENSE') -Force -ErrorAction SilentlyContinue
$assetsSrc = Join-Path $repo '5sTweaksApp\5sTweaks\Assets'
$assetsDst = Join-Path $out 'Assets'
if (Test-Path $assetsSrc) { Copy-Item $assetsSrc $assetsDst -Recurse -Force }
Copy-Item (Join-Path $repo 'Run-5sTweaks.ps1') (Join-Path $out 'Run-5sTweaks.ps1') -Force
$launchBat = Join-Path $repo 'scripts\Launch-5sTweaks.bat'
if (Test-Path $launchBat) {
    @"
@echo off
title 5s Tweaks
cd /d "%~dp0"
echo Starting 5s Tweaks — click YES on UAC...
powershell -NoProfile -Command "Start-Process -FilePath '%~dp05sTweaks.exe' -Verb RunAs -WorkingDirectory '%~dp0'"
"@ | Set-Content (Join-Path $out 'Launch-5sTweaks.bat') -Encoding ASCII
}

$exe = Join-Path $out '5sTweaks.exe'
if (-not (Test-Path $exe)) { throw "Publish failed - exe not found: $exe" }

Write-Host "Done. Portable exe: $exe" -ForegroundColor Green
Write-Host "End users: double-click only dist\5sTweaks-Portable\5sTweaks.exe" -ForegroundColor Cyan
