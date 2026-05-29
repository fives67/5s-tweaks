
$names = @(
    'SysMain', 'WSearch', 'DiagTrack', 'dmwappushservice', 'MapsBroker', 'CDPSvc', 'WpnService',
    'WpnUserService', 'OneSyncSvc', 'InstallService', 'DoSvc', 'UsoSvc', 'WaaSMedicSvc',
    'XblAuthManager', 'XblGameSave', 'XboxGipSvc', 'XboxNetApiSvc', 'RetailDemo', 'PhoneSvc',
    'MessagingService', 'WMPNetworkSvc', 'edgeupdate', 'edgeupdatem', 'WinDefend', 'WdNisSvc', 'Sense'
)
foreach ($n in $names) {
    $p = "HKLM:\SYSTEM\CurrentControlSet\Services\$n"
    if (Test-Path $p) {
        Set-ItemProperty -Path $p -Name 'Start' -Value 4 -Type DWord -Force -ErrorAction SilentlyContinue
    }
    sc.exe config $n start= disabled 2>$null | Out-Null
    sc.exe stop $n 2>$null | Out-Null
}
foreach ($proc in @(
    'SearchHost', 'SearchIndexer', 'WidgetService', 'Widgets', 'GameBar', 'MsMpEng', 'NisSrv',
    'MicrosoftEdgeUpdate', 'SecurityHealthSystray', 'PhoneExperienceHost', 'YourPhoneAppProxy',
    'Copilot', 'StartMenuExperienceHost', 'ShellExperienceHost', 'msedgewebview2'
)) {
    Get-Process -Name $proc -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
}
