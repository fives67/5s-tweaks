function Invoke-S5NonEssentialKill {
    Write-S5Log '=== Non-essential Windows trim ===' 'WARN'

    foreach ($svc in @(
        'Fax', 'MapsBroker', 'RetailDemo', 'PhoneSvc', 'MessagingService', 'PcaSvc',
        'WbioSrvc', 'CscService', 'SharedAccess', 'TabletInputService', 'TapiSrv',
        'WMPNetworkSvc', 'WSearch', 'SysMain', 'DiagTrack', 'dmwappushservice',
        'WerSvc', 'wercplsupport', 'wisvc', 'WalletService', 'MixedRealityOpenXRSvc',
        'SmsRouter', 'PrintNotify', 'PrintWorkflowUserSvc', 'Spooler', 'Fax',
        'RemoteRegistry', 'RemoteAccess', 'SessionEnv', 'TermService', 'UmRdpService',
        'DoSvc', 'UsoSvc', 'WaaSMedicSvc', 'BITS', 'edgeupdate', 'edgeupdatem',
        'InstallService', 'WSService', 'ClipSVC', 'VacSvc', 'WarpJITSvc',
        'XblAuthManager', 'XblGameSave', 'XboxGipSvc', 'XboxNetApiSvc',
        'BcastDVRUserService', 'CaptureService', 'CDPSvc', 'CDPUserSvc', 'WpnService', 'WpnUserService',
        'OneSyncSvc', 'P9RdrService', 'PenService', 'UdkUserSvc', 'UnistoreSvc', 'UserDataSvc',
        'lfsvc', 'MapsBroker', 'NaturalAuthentication', 'SensorDataService', 'SensorService', 'SensrSvc',
        'SCardSvr', 'SCPolicySvc', 'SNMPTRAP', 'SSDPSRV', 'SstpSvc', 'WdiServiceHost', 'WdiSystemHost',
        'WebClient', 'Wecsvc', 'WEPHOSTSVC', 'WManSvc', 'wmiApSrv', 'FrameServer', 'FrameServerMonitor',
        'GraphicsPerfSvc', 'HomeGroupListener', 'HomeGroupProvider', 'icssvc', 'NetTcpPortSharing',
        'PerfHost', 'pla', 'QWAVE', 'RasAuto', 'RasMan', 'RmSvc', 'RpcLocator', 'seclogon',
        'shpamsvc', 'smphost', 'svsvc', 'swprv', 'TieringEngineService', 'TrkWks', 'TroubleshootingSvc',
        'tzautoupdate', 'vmicguestinterface', 'vmicheartbeat', 'vmickvpexchange', 'vmicrdv', 'vmicshutdown',
        'vmictimesync', 'vmicvmsession', 'vmicvss', 'VSS', 'W32Time', 'wcncsvc', 'WiaRpc', 'WinRM',
        'wlidsvc', 'wlpasvc', 'WPDBusEnum'
    )) {
        Disable-S5Service -Name $svc -ErrorAction SilentlyContinue
    }

    $optional = @(
        'Internet-Explorer-Optional-amd64', 'MediaPlayback', 'WindowsMediaPlayer',
        'WorkFolders-Client', 'Printing-PrintToPDFServices-Features', 'Printing-XPSServices-Features'
    )
    foreach ($cap in $optional) {
        try {
            Disable-WindowsOptionalFeature -Online -FeatureName $cap -NoRestart -ErrorAction SilentlyContinue | Out-Null
        } catch { }
    }

    dism /online /Disable-Feature /FeatureName:WorkFolders-Client /Quiet /NoRestart 2>$null | Out-Null

    Write-S5Log 'Non-essential services/features trimmed — reboot required' 'OK'
}
