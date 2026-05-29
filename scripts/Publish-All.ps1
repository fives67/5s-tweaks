param(
    [string]$Version = "90"
)

$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
$proj = Join-Path $root "5sTweaksApp\5sTweaks.csproj"
$setupProj = Join-Path $root "5sTweaksApp\5sTweaksSetup\5sTweaksSetup.csproj"
$buildGRes = Join-Path $root "scripts\Build-GResources.ps1"
$payloadDir = Join-Path $root "5sTweaksApp\PortablePayload"
$zipPath = Join-Path $payloadDir "portable-payload.zip"
$setupPayloadDir = Join-Path $root "5sTweaksApp\5sTweaksSetup\SetupPayload"
$setupZip = Join-Path $setupPayloadDir "full-install.zip"
$distRoot = Join-Path $root "dist"
$staging = Join-Path $distRoot "_build-staging-v$Version"
$portableOut = Join-Path $distRoot "5sTweaks-Portable.exe"
$setupOut = Join-Path $distRoot "5sTweaks-Setup.exe"
$buildLog = Join-Path $distRoot "build-log.txt"

function Write-BuildLog {
    param([string]$Text)
    New-Item -ItemType Directory -Path $distRoot -Force | Out-Null
    $ts = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    Add-Content -Path $buildLog -Value "[$ts] $Text"
}

function Assert-DotnetOk {
    param([string]$Label)
    if ($LASTEXITCODE -ne 0) { throw "$Label failed (exit $LASTEXITCODE)" }
}

Write-Host "=== 5s Tweaks - building 2 single-file downloads ===" -ForegroundColor Cyan
New-Item -ItemType Directory -Path $distRoot -Force | Out-Null

$prevPortable = if (Test-Path $portableOut) { Get-Item $portableOut } else { $null }
$prevSetup = if (Test-Path $setupOut) { Get-Item $setupOut } else { $null }
if (Test-Path $buildLog) { Remove-Item $buildLog -Force }

try {
    $buildNative = Join-Path $root 'scripts\Build-NativeEngine.ps1'
    if (Test-Path $buildNative) {
        Write-Host ">> Native engine" -ForegroundColor Cyan
        & $buildNative
        Assert-DotnetOk "Native engine"
    }

    Write-Host ">> WPF g.resources" -ForegroundColor Cyan
    if (-not (Test-Path $buildGRes)) { throw "Missing $buildGRes" }
    & $buildGRes
    Assert-DotnetOk "Build-GResources"

    New-Item -ItemType Directory -Path $payloadDir -Force | Out-Null
    $stage = Join-Path $env:TEMP "5s-payload-stage-$Version"
    if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
    New-Item -ItemType Directory -Path $stage -Force | Out-Null
    foreach ($name in @('Data', 'Modules', 'version.json')) {
        $src = Join-Path $root $name
        if (Test-Path $src) { Copy-Item $src (Join-Path $stage $name) -Recurse -Force }
    }
    $stageAssets = Join-Path $stage 'Assets'
    New-Item -ItemType Directory -Path $stageAssets -Force | Out-Null
    foreach ($assetsSrc in @((Join-Path $root 'Assets'), (Join-Path $root '5sTweaksApp\5sTweaks\Assets'))) {
        if (Test-Path $assetsSrc) { Copy-Item $assetsSrc $stageAssets -Recurse -Force }
    }
    $gpuSrc = Join-Path $root 'Assets\GpuGuides'
    $gpuDst = Join-Path $stageAssets 'GpuGuides'
    New-Item -ItemType Directory -Path $gpuDst -Force | Out-Null
    if (Test-Path $gpuSrc) {
        Copy-Item (Join-Path $gpuSrc '*.png') $gpuDst -Force
        $gpuCount = @(Get-ChildItem $gpuDst -Filter '*.png' -ErrorAction SilentlyContinue).Count
        Write-Host "GPU guides in payload: $gpuCount images" -ForegroundColor Green
        if ($gpuCount -lt 5) { throw "Need 5 GPU guide PNGs in Assets\GpuGuides (found $gpuCount)" }
    } else {
        throw "Missing folder: $gpuSrc"
    }
    $nvClean = Join-Path $root 'Assets\Tools\NVCleanstall_1.16.0.exe'
    if (-not (Test-Path $nvClean)) { throw "Missing NVCleanstall: $nvClean" }
    $stageTools = Join-Path $stageAssets 'Tools'
    New-Item -ItemType Directory -Path $stageTools -Force | Out-Null
    Copy-Item $nvClean (Join-Path $stageTools 'NVCleanstall_1.16.0.exe') -Force
    Write-Host "NVCleanstall bundled in payload" -ForegroundColor Green
    foreach ($icoSrc in @(
        (Join-Path $root '5sTweaksApp\assets\app.ico'),
        (Join-Path $root '5sTweaksApp\app.ico')
    )) {
        if (Test-Path $icoSrc) {
            Copy-Item $icoSrc (Join-Path $stageAssets 'app.ico') -Force
            Write-Host "Tray icon bundled: app.ico" -ForegroundColor Green
            break
        }
    }
    if (Test-Path $zipPath) { Remove-Item $zipPath -Force }
    Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $zipPath -Force
    Copy-Item $zipPath (Join-Path $root '5sTweaksApp\S5Tweaks.PortablePayload.portable-payload.zip') -Force

    if (Test-Path $staging) { Remove-Item $staging -Recurse -Force }
    Write-Host ">> Staging publish (setup payload)" -ForegroundColor Cyan
    dotnet publish $proj -c Release -r win-x64 --self-contained true -p:PublishSingleFile=false -o $staging
    Assert-DotnetOk "Staging publish"

    $portableTemp = Join-Path $env:TEMP "5sTweaks-portable-single-$Version"
    if (Test-Path $portableTemp) { Remove-Item $portableTemp -Recurse -Force }
    Write-Host ">> Portable single-file" -ForegroundColor Cyan
    dotnet publish $proj -c Release -r win-x64 --self-contained true -p:PublishSingleFile=true -p:IncludeNativeLibrariesForSelfExtract=true -p:EnableCompressionInSingleFile=true -o $portableTemp
    Assert-DotnetOk "Portable publish"
    $portableBuilt = Join-Path $portableTemp "5sTweaks.exe"
    if (-not (Test-Path $portableBuilt)) { throw "Portable exe not found: $portableBuilt" }

    if (-not (Test-Path $setupProj)) { throw "Setup project missing: $setupProj" }
    New-Item -ItemType Directory -Path $setupPayloadDir -Force | Out-Null
    if (Test-Path $setupZip) { Remove-Item $setupZip -Force }
    Compress-Archive -Path (Join-Path $staging '*') -DestinationPath $setupZip -Force

    $setupTemp = Join-Path $env:TEMP "5sTweaks-setup-single-$Version"
    if (Test-Path $setupTemp) { Remove-Item $setupTemp -Recurse -Force }
    Write-Host ">> Setup single-file" -ForegroundColor Cyan
    dotnet publish $setupProj -c Release -r win-x64 --self-contained true -p:PublishSingleFile=true -p:IncludeNativeLibrariesForSelfExtract=true -p:EnableCompressionInSingleFile=true -o $setupTemp
    Assert-DotnetOk "Setup publish"
    $setupBuilt = Join-Path $setupTemp "5sTweaks-Setup.exe"
    if (-not (Test-Path $setupBuilt)) { throw "Setup exe not found: $setupBuilt" }

    $portableTmp = Join-Path $distRoot "_5sTweaks-Portable.exe.tmp"
    $setupTmp = Join-Path $distRoot "_5sTweaks-Setup.exe.tmp"
    Copy-Item $portableBuilt $portableTmp -Force
    Copy-Item $setupBuilt $setupTmp -Force
    Move-Item $portableTmp $portableOut -Force
    Move-Item $setupTmp $setupOut -Force

    $keep = @('5sTweaks-Portable.exe', '5sTweaks-Setup.exe', 'LICENSE')
    Get-ChildItem $distRoot -File | Where-Object { $keep -notcontains $_.Name } | Remove-Item -Force -ErrorAction SilentlyContinue

    if (Test-Path $staging) { Remove-Item $staging -Recurse -Force }
    $licenseSrc = Join-Path $root 'LICENSE'
    if (Test-Path $licenseSrc) {
        Copy-Item $licenseSrc (Join-Path $distRoot 'LICENSE') -Force
    }

    Write-Host ""
    Write-Host "DONE" -ForegroundColor Green
    foreach ($f in @($portableOut, $setupOut)) {
        $mb = [math]::Round((Get-Item $f).Length / 1MB, 1)
        Write-Host "  $f  ($mb MB)"
    }
}
catch {
    $msg = $_.Exception.Message
    if ($_.ScriptStackTrace) { $msg += "`n`n$($_.ScriptStackTrace)" }
    Write-Host "BUILD FAILED: $msg" -ForegroundColor Red
    Write-BuildLog $msg
    if ($prevPortable) { Copy-Item $prevPortable.FullName $portableOut -Force }
    if ($prevSetup) { Copy-Item $prevSetup.FullName $setupOut -Force }
    exit 1
}
