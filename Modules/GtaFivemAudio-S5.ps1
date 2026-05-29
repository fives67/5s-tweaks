$script:Root = $global:S5Root

function Set-S5RegDword {
    param([string]$Path, [string]$Name, [int]$Value)
    if (-not (Test-Path $Path)) { New-Item -Path $Path -Force | Out-Null }
    Set-ItemProperty -Path $Path -Name $Name -Value $Value -Type DWord -Force -ErrorAction SilentlyContinue
}

function Repair-S5GtaSettingsXml {
    $paths = @(
        (Join-Path $env:USERPROFILE 'Documents\Rockstar Games\GTA V\settings.xml'),
        (Join-Path $env:USERPROFILE 'OneDrive\Documents\Rockstar Games\GTA V\settings.xml')
    )
    $fixed = 0
    foreach ($p in $paths) {
        if (-not (Test-Path $p)) { continue }
        try {
            [xml]$xml = Get-Content $p -Raw -Encoding UTF8
            $changed = $false
            foreach ($node in $xml.SelectNodes('//Item')) {
                $name = $node.GetAttribute('name')
                if (-not $name) { continue }
                if ($name -match 'Volume|Audio|Radio|Music|SFX|Dialogue|Output') {
                    $val = $node.GetAttribute('value')
                    if ($val -eq '0' -or $val -eq 'false') {
                        if ($name -match 'Mute|Disabled') { continue }
                        $node.SetAttribute('value', '10')
                        $changed = $true
                    }
                }
            }
            if ($changed) {
                $xml.Save($p)
                $fixed++
                Write-S5Log "GTA settings.xml volumes restored: $p" 'OK'
            }
        } catch {
            Write-S5Log "GTA settings.xml skip $p : $_" 'WARN'
        }
    }
    return $fixed
}

function Invoke-S5RestartAudioStack {
    foreach ($svc in @('Audiosrv', 'AudioEndpointBuilder')) {
        try {
            $s = Get-Service -Name $svc -ErrorAction SilentlyContinue
            if ($s -and $s.Status -ne 'Running') { Start-Service $svc -ErrorAction SilentlyContinue }
            Restart-Service $svc -Force -ErrorAction SilentlyContinue
            Write-S5Log "Restarted $svc" 'OK'
        } catch {
            Write-S5Log "Audio service $svc : $_" 'WARN'
        }
    }
}

function Invoke-S5WindowsAudioDuckingFix {
    
    Set-S5RegDword -Path 'HKCU:\Software\Microsoft\Multimedia\Audio' -Name 'UserDuckingPreference' -Value 3
    Set-S5RegDword -Path 'HKCU:\Software\Microsoft\Multimedia\Audio\Journal' -Name 'UserDuckingPreference' -Value 3

    
    Set-S5RegDword -Path 'HKCU:\System\GameConfigStore' -Name 'GameDVR_Enabled' -Value 0
    Set-S5RegDword -Path 'HKCU:\Software\Microsoft\GameBar' -Name 'AutoGameModeEnabled' -Value 0
    Set-S5RegDword -Path 'HKCU:\Software\Microsoft\GameBar' -Name 'UseNexusForGameBarEnabled' -Value 0

    
    Set-S5RegDword -Path 'HKCU:\Software\Microsoft\Multimedia\Audio' -Name 'UserPreferredCommunicationApp' -Value 0

    Write-S5Log 'Windows audio ducking / Game Bar capture — fixed for GTA' 'OK'
}

function Invoke-S5DisableAudioEnhancementsGlobally {
    $render = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\MMDevices\Audio\Render'
    if (-not (Test-Path $render)) { return }
    Get-ChildItem $render -ErrorAction SilentlyContinue | ForEach-Object {
        $fx = Join-Path $_.PSPath 'FxProperties'
        if (Test-Path $fx) {
            Set-ItemProperty -Path $fx -Name '{fc52a749-4be9-4510-896e-966ba6525980},3' -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
        }
        $prop = Join-Path $_.PSPath 'Properties'
        if (Test-Path $prop) {
            Set-ItemProperty -Path $prop -Name '{a45c254e-df1c-4efd-8020-67d146a850e0},2' -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
        }
    }
    Write-S5Log 'Disabled audio enhancements on playback devices (fixes silent 3D audio)' 'OK'
}

function Invoke-S5FivemAudioConvars {
    $fivem = Join-Path $env:LOCALAPPDATA 'FiveM\FiveM.app'
    $citizen = Join-Path $fivem 'citizen'
    if (-not (Test-Path $citizen)) { return }
    $cfgDir = Join-Path $fivem 'cache'
    Write-S5Log 'FiveM: in-game Settings → Audio → Master + SFX + Music above 80%. Voice chat device = your headphones.' 'INFO'
    Write-S5Log 'FiveM: Esc → Settings → Voice Chat → Voice Chat Volume 100%, correct input/output device.' 'INFO'
}

function Invoke-S5GtaFivemAudioRepair {
    Write-S5Log '=== GTA / FiveM AUDIO REPAIR ===' 'WARN'
    Write-S5Log 'This does NOT blame prior tweaks — fixes Windows + Rockstar routing.' 'INFO'

    Invoke-S5WindowsAudioDuckingFix
    Invoke-S5DisableAudioEnhancementsGlobally
    Repair-S5GtaSettingsXml | Out-Null
    Invoke-S5RestartAudioStack
    Invoke-S5FivemAudioConvars

    
    Set-S5RegDword -Path 'HKCU:\Software\Rockstar Games\Grand Theft Auto V' -Name 'Mute' -Value 0

    $cfg = Join-Path $script:Root 'Config'
    if (-not (Test-Path $cfg)) { New-Item -ItemType Directory -Path $cfg -Force | Out-Null }
    @{
        utc = (Get-Date).ToUniversalTime().ToString('o')
        steps = @(
            'Windows ducking off',
            'Audio enhancements off',
            'GTA settings.xml checked',
            'Audio services restarted'
        )
        inGame = @(
            'GTA Settings → Audio → Master, SFX, Music, Dialogue = 100%',
            'Use same output as Windows (headphones/speakers, not dead HDMI)',
            'FiveM → Settings → Audio + Voice Chat devices',
            'Close Discord overlay if voices work but guns do not'
        )
    } | ConvertTo-Json -Depth 4 | Set-Content (Join-Path $cfg 'gta-audio-repair.json') -Encoding UTF8

    Write-S5Log 'AUDIO REPAIR done — launch GTA, test gunshot. If still broken: set Windows default playback to your headset.' 'OK'
    try {
        Start-Process 'mmsys.cpl' -ErrorAction SilentlyContinue
    } catch { }
}
