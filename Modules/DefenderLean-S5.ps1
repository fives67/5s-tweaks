function Invoke-S5DefenderLean {
    Invoke-S5DefenderOffMax
}

function Invoke-S5DefenderOffMax {
    Write-S5Log '=== Defender OFF MAX (tamper bypass — no Windows Security app) ===' 'WARN'

    . (Join-Path $global:S5Root 'Modules\TamperBypass-S5.ps1')
    Invoke-S5TamperBypass

    $policies = @(
        @{ P = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender'; N = 'DisableAntiSpyware'; V = 1 },
        @{ P = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender'; N = 'DisableAntiVirus'; V = 1 },
        @{ P = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Real-Time Protection'; N = 'DisableRealtimeMonitoring'; V = 1 },
        @{ P = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Real-Time Protection'; N = 'DisableBehaviorMonitoring'; V = 1 },
        @{ P = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Real-Time Protection'; N = 'DisableOnAccessProtection'; V = 1 },
        @{ P = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Real-Time Protection'; N = 'DisableScanOnRealtimeEnable'; V = 1 },
        @{ P = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Spynet'; N = 'SpynetReporting'; V = 0 },
        @{ P = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Spynet'; N = 'SubmitSamplesConsent'; V = 2 },
        @{ P = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\MpEngine'; N = 'MpEnablePus'; V = 0 }
    )
    foreach ($r in $policies) {
        Set-S5Reg -Path $r.P -Name $r.N -Value $r.V -Backup -ErrorAction SilentlyContinue
    }

    foreach ($svc in @(
        'WinDefend', 'WdNisSvc', 'WdNisSrv', 'WdBoot', 'WdFilter', 'Sense', 'WdNisDrv',
        'SecurityHealthService', 'wscsvc', 'MDCoreSvc', 'SgrmBroker', 'SgrmAgent', 'webthreatdefsvc'
    )) {
        Disable-S5Service -Name $svc
    }

    $run = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run'
    Remove-ItemProperty -Path $run -Name 'SecurityHealth' -Force -ErrorAction SilentlyContinue
    Remove-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name 'SecurityHealth' -Force -ErrorAction SilentlyContinue

    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Notifications\Settings\Windows.SystemToast.SecurityAndMaintenance' -Name 'Enabled' -Value 0 -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Security Center' -Name 'AntiVirusDisableNotify' -Value 1 -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Security Center' -Name 'UpdatesDisableNotify' -Value 1 -ErrorAction SilentlyContinue

    Write-S5Log 'Defender OFF MAX complete — reboot. MsMpEng should stay gone after boot enforce runs.' 'OK'
}
