function Invoke-S5StartupAnnihilator {
    Write-S5Log '=== STARTUP ANNIHILATOR ===' 'WARN'
    $removed = 0

    foreach ($root in @('HKCU:\Software\Microsoft\Windows\CurrentVersion\Run',
                       'HKCU:\Software\Microsoft\Windows\CurrentVersion\RunOnce',
                       'HKLM:\Software\Microsoft\Windows\CurrentVersion\Run',
                       'HKLM:\Software\Microsoft\Windows\CurrentVersion\RunOnce')) {
        if (-not (Test-Path $root)) { continue }
        Get-ItemProperty $root -ErrorAction SilentlyContinue | Get-Member -MemberType NoteProperty |
            Where-Object { $_.Name -notin @('PSPath', 'PSParentPath', 'PSChildName', 'PSDrive', 'PSProvider') } |
            ForEach-Object {
                $name = $_.Name
                $val = (Get-ItemProperty $root -Name $name -ErrorAction SilentlyContinue).$name
                $s = [string]$val
                if ($s -match 'OneDrive|Microsoft|Edge|Teams|Copilot|Xbox|GameBar|Skype|Phone Link|YourPhone|Update|WebView|Widget|Clipchamp|Solitaire|GetHelp|Feedback|OfficeHub|CrossDevice|WidgetsPlatform') {
                    try {
                        Remove-ItemProperty -Path $root -Name $name -Force -ErrorAction Stop
                        $removed++
                        Write-S5Log "Startup reg removed: $name" 'OK'
                    } catch { }
                }
            }
    }

    foreach ($folder in @(
        [Environment]::GetFolderPath('Startup'),
        [Environment]::GetFolderPath('CommonStartup')
    )) {
        if (-not (Test-Path $folder)) { continue }
        Get-ChildItem $folder -ErrorAction SilentlyContinue | ForEach-Object {
            if ($_.Name -match 'OneDrive|Edge|Teams|Copilot|Xbox|Skype|Phone|Update|WebView|Microsoft') {
                try { Remove-Item $_.FullName -Recurse -Force; $removed++ } catch { }
            }
        }
    }

    $taskPatterns = @(
        '*Microsoft*', '*OneDrive*', '*Edge*', '*Xbox*', '*Copilot*', '*Office*',
        '*Clipchamp*', '*Feedback*', '*Maps*', '*YourPhone*', '*CrossDevice*',
        '*Widgets*', '*GameBar*', '*Skype*', '*Teams*', '*Bing*', '*Uso*', '*UpdateOrchestrator*'
    )
    foreach ($pat in $taskPatterns) {
        Get-ScheduledTask -TaskPath '\' -ErrorAction SilentlyContinue | Where-Object { $_.TaskName -like $pat } |
            ForEach-Object {
                try {
                    Disable-ScheduledTask -TaskName $_.TaskName -TaskPath $_.TaskPath -ErrorAction SilentlyContinue | Out-Null
                    $removed++
                } catch { }
            }
    }

    Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run' -Name 'MicrosoftEdgeAutoLaunch' -Value 0 -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' -Name 'SystemPaneSuggestionsEnabled' -Value 0 -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' -Name 'SilentInstalledAppsEnabled' -Value 0 -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' -Name 'SubscribedContent-338388Enabled' -Value 0 -ErrorAction SilentlyContinue

    Write-S5Log "Startup annihilator: $removed entries/tasks trimmed" 'OK'
}
