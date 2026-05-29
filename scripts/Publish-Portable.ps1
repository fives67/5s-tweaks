param(
    [string]$Version = "50",
    [switch]$SingleExe
)

$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
if (-not (Test-Path (Join-Path $root "5sTweaksApp\5sTweaks\5sTweaks.csproj"))) {
    throw "Run from repo root scripts folder (expected 5sTweaksApp beside scripts)"
}
$proj = Join-Path $root "5sTweaksApp\5sTweaks\5sTweaks.csproj"
$payloadDir = Join-Path $root "5sTweaksApp\5sTweaks\PortablePayload"
$zipPath = Join-Path $payloadDir "portable-payload.zip"
$outFolder = Join-Path $root "dist\5sTweaks-Portable-v$Version"
$outZip = Join-Path $root "dist\5sTweaks-Portable-v$Version.zip"

Write-Host "=== 5s Tweaks portable build v$Version ===" -ForegroundColor Cyan

New-Item -ItemType Directory -Path $payloadDir -Force | Out-Null
$stage = Join-Path $env:TEMP "5s-payload-stage"
if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
New-Item -ItemType Directory -Path $stage -Force | Out-Null
foreach ($name in @('Data', 'Modules', 'Assets', 'version.json')) {
    $src = Join-Path $root $name
    if (Test-Path $src) { Copy-Item $src (Join-Path $stage $name) -Recurse -Force }
}
if (Test-Path $zipPath) { Remove-Item $zipPath -Force }
Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $zipPath -Force
Write-Host "Embedded payload: $([math]::Round((Get-Item $zipPath).Length / 1MB, 1)) MB" -ForegroundColor Green

if (Test-Path $outFolder) { Remove-Item $outFolder -Recurse -Force }

$pubArgs = @(
    "publish", $proj,
    "-c", "Release",
    "-r", "win-x64",
    "--self-contained", "true",
    "-p:PublishSingleFile=$($SingleExe.IsPresent)",
    "-p:IncludeNativeLibrariesForSelfExtract=true",
    "-p:EnableCompressionInSingleFile=true",
    "-p:PublishReadyToRun=true",
    "-o", $outFolder
)
dotnet @pubArgs
if ($LASTEXITCODE -ne 0) { throw "dotnet publish failed" }

$required = @('5sTweaks.exe', 'Data', 'Modules', 'version.json')
$missing = @()
foreach ($r in $required) {
    if (-not (Test-Path (Join-Path $outFolder $r))) { $missing += $r }
}
if ($missing.Count -gt 0) { throw "Publish missing: $($missing -join ', ')" }

$regCount = (Get-ChildItem (Join-Path $outFolder 'Data\SummerHouse\Regs') -Filter *.reg -ErrorAction SilentlyContinue).Count
Write-Host "Summer regs: $regCount" -ForegroundColor Green

if (Test-Path $outZip) { Remove-Item $outZip -Force }
Compress-Archive -Path (Join-Path $outFolder '*') -DestinationPath $outZip -Force

$readme = @"
5s Tweaks — portable (no install needed)
======================================
1. Extract this ZIP anywhere (Desktop is fine).
2. Open the folder and run 5sTweaks.exe (right-click Run as administrator for Apply).
3. Scan → LOAD FULL OPTI → Apply → Restart.

Requires: Windows 10 or 11 (64-bit). .NET is included — nothing else to install.

Do NOT send only the .exe unless you used the SingleExe build — use the full ZIP folder.
"@
Set-Content (Join-Path $outFolder 'READ-FIRST.txt') $readme -Encoding UTF8

Write-Host ""
Write-Host "DONE" -ForegroundColor Cyan
Write-Host "  Folder: $outFolder"
Write-Host "  Send friends: $outZip"
if ($SingleExe) { Write-Host "  Single EXE mode: payload embeds on first run" -ForegroundColor Yellow }
