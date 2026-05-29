

param([switch]$NoRelaunch)

$ErrorActionPreference = 'Stop'

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)

if (-not $isAdmin) {
    if ($NoRelaunch) {
        Write-Host '[5s Tweaks] Run as administrator.' -ForegroundColor Red
        exit 1
    }
    $psExe = Join-Path $env:Windir 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"", '-NoRelaunch')
    $proc = Start-Process -FilePath $psExe -Verb RunAs -ArgumentList $argList -Wait -PassThru
    exit $(if ($null -ne $proc.ExitCode) { $proc.ExitCode } else { 0 })
}

Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force | Out-Null

$global:S5Root = if ($PSScriptRoot) { $PSScriptRoot } else { Split-Path -Parent $MyInvocation.MyCommand.Path }
$global:S5DataRoot = Join-Path $global:S5Root 'Data'

$launchHygiene = Join-Path $global:S5Root 'Modules\SessionHygieneLaunch-S5.ps1'
if (Test-Path $launchHygiene) {
    . $launchHygiene
    $null = Invoke-S5SessionHygieneLaunch
}

$wpfExe = Join-Path $global:S5Root '5sTweaks.exe'
if (-not (Test-Path $wpfExe)) {
    $wpfExe = Join-Path $global:S5Root 'dist\5sTweaks.exe'
}

if ((Test-Path -LiteralPath $wpfExe) -and -not $env:S5_FORCE_PS_UI) {
    Start-Process -FilePath $wpfExe -WorkingDirectory (Split-Path $wpfExe -Parent) -ArgumentList '--elevated'
    exit 0
}

foreach ($name in @('S5-Common.ps1', 'Crypto-S5.ps1', 'SystemDetect.ps1', 'TweakCatalog.ps1', 'TweaksEngine.ps1', 'Show-S5UI.ps1')) {
    $path = Join-Path $global:S5Root "Modules\$name"
    if (-not (Test-Path $path)) { Write-Error "Missing module: $path" }
    . $path
}

Start-S5UI
