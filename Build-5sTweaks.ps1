

param(
    [ValidateSet('None', 'Patch', 'Minor')]
    [string]$Bump = 'None',
    [switch]$SkipExe,
    [switch]$SkipPortable
)

$ErrorActionPreference = 'Stop'
$Root = $PSScriptRoot
$versionPath = Join-Path $Root 'version.json'

function Update-S5VersionFile {
    param([string]$Level)
    $v = Get-Content $versionPath -Raw | ConvertFrom-Json
    if (-not $v.semver) { $v | Add-Member -NotePropertyName semver -NotePropertyValue (@{}) }
    $maj = [int]$v.semver.major
    $min = [int]$v.semver.minor
    $pat = [int]$v.semver.patch
    switch ($Level) {
        'Patch' { $min += 1; $pat = 0 }
        'Minor' { $maj += 1; $min = 0; $pat = 0 }
    }
    $v.semver.major = $maj
    $v.semver.minor = $min
    $v.semver.patch = $pat
    $v.version = "$maj.$min.$pat"
    $v | ConvertTo-Json -Depth 5 | Set-Content -Path $versionPath -Encoding UTF8
    Write-Host "Version bumped to v$maj.$min (file: $versionPath)" -ForegroundColor Green
}

if ($Bump -ne 'None') { Update-S5VersionFile -Level $Bump }

$display = (Get-Content $versionPath -Raw | ConvertFrom-Json)
$verLabel = "v$($display.semver.major).$($display.semver.minor)"
Write-Host "Building 5s Tweaks $verLabel ..." -ForegroundColor Cyan

$parseErrors = @()
Get-ChildItem $Root -Filter *.ps1 -Recurse | ForEach-Object {
    $tokens = $null
    $errs = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile($_.FullName, [ref]$tokens, [ref]$errs)
    if ($errs) { $parseErrors += "$($_.Name): $($errs[0].Message)" }
}
if ($parseErrors) {
    $parseErrors | ForEach-Object { Write-Host $_ -ForegroundColor Red }
    throw 'PowerShell parser errors — fix before building.'
}
Write-Host 'Parser: OK' -ForegroundColor Green

$portableRoot = Join-Path $Root 'Portable\5sTweaks'
if (-not $SkipPortable) {
    if (Test-Path $portableRoot) { Remove-Item $portableRoot -Recurse -Force }
    New-Item -ItemType Directory -Path $portableRoot -Force | Out-Null
    $copyItems = @('Run-5sTweaks.ps1', '5sTweaks.ps1', 'version.json', 'README.md', 'Data', 'Modules', 'UI', 'Assets')
    foreach ($item in $copyItems) {
        $src = Join-Path $Root $item
        Copy-Item -Path $src -Destination (Join-Path $portableRoot $item) -Recurse -Force
    }
    @('Backups', 'Config') | ForEach-Object {
        $d = Join-Path $portableRoot $_
        if (-not (Test-Path $d)) { New-Item -ItemType Directory -Path $d -Force | Out-Null }
    }
    Write-Host "Portable package: $portableRoot" -ForegroundColor Green
}

if (-not $SkipExe) {
    $dotnet = Get-Command dotnet -ErrorAction SilentlyContinue
    if ($dotnet) {
        $sln = Join-Path $Root '5sTweaksApp\5sTweaks.sln'
        if (Test-Path $sln) {
            Push-Location (Join-Path $Root '5sTweaksApp')
            try {
                & dotnet publish '5sTweaks\5sTweaks.csproj' -c Release -r win-x64 --self-contained false -o (Join-Path $Root 'Portable\5sTweaks\bin')
                Write-Host 'Published 5sTweaks.exe to Portable\5sTweaks\bin' -ForegroundColor Green
            } finally { Pop-Location }
        }
    } else {
        Write-Host 'dotnet SDK not found — skipped exe publish. Use Run-5sTweaks.ps1.' -ForegroundColor Yellow
    }
}

Write-Host "`nDone. Run portable: Portable\5sTweaks\Run-5sTweaks.ps1" -ForegroundColor Cyan
Write-Host "Current version: $verLabel" -ForegroundColor Cyan
