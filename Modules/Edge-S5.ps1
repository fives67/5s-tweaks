$script:Root = $global:S5Root

function Stop-S5EdgeProcesses {
    foreach ($n in @('msedge', 'msedgewebview2', 'MicrosoftEdgeUpdate', 'MicrosoftEdge', 'identity_helper', 'elevation_service')) {
        Get-Process -Name $n -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    }
    Write-S5Log 'Edge processes stopped' 'OK'
}

function Disable-S5EdgeServices {
    foreach ($svc in @(
        'edgeupdate', 'edgeupdatem', 'MicrosoftEdgeElevationService',
        'MicrosoftEdge', 'edgewebview', 'EdgeUpdate', 'MicrosoftEdgeSH',
        'edgeupdate', 'EdgeUpdateOnDemand', 'MicrosoftEdgeUpdateTaskUser',
        'MicrosoftEdgeUpdateTaskMachine', 'edgeupdatem', 'MicrosoftEdgeUpdate'
    )) {
        $p = "HKLM:\SYSTEM\CurrentControlSet\Services\$svc"
        if (Test-Path $p) {
            try { Backup-S5RegistryValue -Path $p -Name 'Start' } catch { }
            Set-ItemProperty -Path $p -Name 'Start' -Value 4 -Type DWord -Force -ErrorAction SilentlyContinue
            Stop-Service -Name $svc -Force -ErrorAction SilentlyContinue
            Write-S5Log "Edge service disabled: $svc" 'OK'
        }
    }
}

function Disable-S5EdgeScheduledTasks {
    Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object {
        $_.TaskName -match 'Edge' -or $_.TaskPath -match 'Edge' -or $_.TaskName -match 'MicrosoftEdge'
    } | ForEach-Object {
        try {
            Disable-ScheduledTask -TaskName $_.TaskName -TaskPath $_.TaskPath -ErrorAction SilentlyContinue | Out-Null
            Unregister-ScheduledTask -TaskName $_.TaskName -TaskPath $_.TaskPath -Confirm:$false -ErrorAction SilentlyContinue | Out-Null
            Write-S5Log "Edge task removed: $($_.TaskPath)$($_.TaskName)" 'OK'
        } catch { }
    }
}

function Remove-S5EdgeAppx {
    $patterns = @(
        'Microsoft.MicrosoftEdge*',
        'Microsoft.Edge.*',
        'Microsoft.MicrosoftEdgeDevToolsClient',
        'Microsoft.Edge.GameAssist'
    )
    foreach ($pat in $patterns) {
        Get-AppxPackage -AllUsers -ErrorAction SilentlyContinue | Where-Object { $_.Name -like $pat } | ForEach-Object {
            try {
                Remove-AppxPackage -Package $_.PackageFullName -AllUsers -ErrorAction Stop
                Write-S5Log "Edge Appx removed: $($_.Name)" 'OK'
            } catch {
                Write-S5Log "Edge Appx skip $($_.Name): $_" 'WARN'
            }
        }
    }
    Get-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue | Where-Object {
        $_.DisplayName -like 'Microsoft.MicrosoftEdge*' -or $_.DisplayName -like 'Microsoft.Edge.*'
    } | ForEach-Object {
        try {
            Remove-AppxProvisionedPackage -Online -PackageName $_.PackageName -ErrorAction Stop
            Write-S5Log "Edge provisioned removed: $($_.DisplayName)" 'OK'
        } catch { }
    }
}

function Invoke-S5EdgeSystemUninstall {
    $roots = @(
        "${env:ProgramFiles(x86)}\Microsoft\Edge\Application",
        "${env:ProgramFiles}\Microsoft\Edge\Application"
    )
    foreach ($root in $roots) {
        if (-not (Test-Path $root)) { continue }
        $setup = Get-ChildItem -Path $root -Recurse -Filter 'setup.exe' -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($setup) {
            Write-S5Log "Running Edge uninstaller: $($setup.FullName)" 'INFO'
            $args = '--uninstall --msedge --force-uninstall --system-level'
            Start-Process -FilePath $setup.FullName -ArgumentList $args -Wait -NoNewWindow -ErrorAction SilentlyContinue
        }
    }
    try {
        winget uninstall --id Microsoft.Edge --force --accept-source-agreements 2>$null | Out-Null
        Write-S5Log 'winget Edge uninstall attempted' 'OK'
    } catch { }
}

function Set-S5EdgeBlockPolicies {
    $edgePolicies = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge'
    if (-not (Test-Path $edgePolicies)) { New-Item -Path $edgePolicies -Force | Out-Null }
    foreach ($pair in @(
        @{ N = 'BackgroundModeEnabled'; V = 0 },
        @{ N = 'StartupBoostEnabled'; V = 0 },
        @{ N = 'HideFirstRunExperience'; V = 1 },
        @{ N = 'BrowserSignin'; V = 0 },
        @{ N = 'RestoreOnStartup'; V = 5 }
    )) {
        Set-S5Reg -Path $edgePolicies -Name $pair.N -Value $pair.V -Backup -ErrorAction SilentlyContinue
    }
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\EdgeUpdate' -Name 'UpdateDefault' -Value 0 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\EdgeUpdate' -Name 'InstallDefault' -Value 0 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKCU:\Software\Microsoft\Edge\Update' -Name 'UpdateDefault' -Value 0 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\EdgeUpdate' -Name 'DoNotUpdateToEdgeWithChromium' -Value 1 -Backup -ErrorAction SilentlyContinue

    
    if (-not (Test-Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Edge')) {
        New-Item -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Edge' -Force | Out-Null
    }
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Edge' -Name 'AllowMicrosoftEdge' -Value 0 -Backup -ErrorAction SilentlyContinue
}

function Remove-S5EdgeLeftovers {
    $paths = @(
        "$env:LOCALAPPDATA\Microsoft\Edge",
        "$env:ProgramData\Microsoft\EdgeUpdate",
        "${env:ProgramFiles(x86)}\Microsoft\Edge",
        "${env:ProgramFiles}\Microsoft\Edge",
        "${env:ProgramFiles(x86)}\Microsoft\EdgeUpdate",
        "${env:ProgramFiles}\Microsoft\EdgeUpdate"
    )
    foreach ($p in $paths) {
        if (Test-Path $p) {
            try {
                Remove-Item $p -Recurse -Force -ErrorAction Stop
                Write-S5Log "Removed folder: $p" 'OK'
            } catch {
                Write-S5Log "Folder locked (reboot then delete): $p" 'WARN'
            }
        }
    }
}

function Invoke-S5EdgeRemoveComplete {
    Write-S5Log '=== 5s REMOVE Microsoft Edge (Brave only) ===' 'WARN'

    . (Join-Path $script:Root 'Modules\Brave-S5.ps1')
    Invoke-S5BravePrepare | Out-Null
    Invoke-S5SetBraveDefaultBrowser

    Stop-S5EdgeProcesses
    Disable-S5EdgeServices
    Disable-S5EdgeScheduledTasks
    Set-S5EdgeBlockPolicies
    Remove-S5EdgeAppx
    Invoke-S5EdgeSystemUninstall
    Stop-S5EdgeProcesses
    Remove-S5EdgeLeftovers

    $run = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
    foreach ($n in @('MicrosoftEdgeAutoLaunch', 'Microsoft Edge Update', 'EdgeUpdate', 'MicrosoftEdgeUpdate')) {
        Remove-ItemProperty -Path $run -Name $n -Force -ErrorAction SilentlyContinue
    }

    Write-S5Log 'Microsoft Edge browser + update services REMOVED. Brave is your browser.' 'OK'
    Write-S5Log 'WebView2 runtime may remain for Discord/Cursor — that is NOT Edge browser.' 'INFO'
    Write-S5Log 'Reboot recommended — fewer msedge/edgeupdate processes after restart' 'WARN'
}

function Invoke-S5EdgeDisableFeatures {
    Invoke-S5EdgeRemoveComplete
}

function Invoke-S5EdgeAnnihilate {
    Write-S5Log '=== EDGE ANNIHILATE (kill + uninstall + block reinstall) ===' 'WARN'
    Invoke-S5EdgeRemoveComplete
    Get-Service -ErrorAction SilentlyContinue | Where-Object { $_.Name -match 'edge|Edge|edgewebview' } | ForEach-Object {
        Disable-S5Service -Name $_.Name -ErrorAction SilentlyContinue
    }
    for ($round = 0; $round -lt 4; $round++) {
        Stop-S5EdgeProcesses
        Get-Process -ErrorAction SilentlyContinue | Where-Object {
            $_.Name -match '^(msedge|msedgewebview2|MicrosoftEdge|identity_helper|elevation_service)$'
        } | Stop-Process -Force -ErrorAction SilentlyContinue
        Start-Sleep -Milliseconds 350
    }
    $takePaths = @(
        "${env:ProgramFiles(x86)}\Microsoft\Edge",
        "${env:ProgramFiles}\Microsoft\Edge",
        "$env:LOCALAPPDATA\Microsoft\Edge",
        "$env:ProgramData\Microsoft\EdgeUpdate"
    )
    foreach ($p in $takePaths) {
        if (-not (Test-Path $p)) { continue }
        cmd.exe /c "takeown /f `"$p`" /r /d y >nul 2>&1 & icacls `"$p`" /grant *S-1-5-32-544:F /t /c >nul 2>&1" | Out-Null
        try {
            Remove-Item $p -Recurse -Force -ErrorAction Stop
            Write-S5Log "Edge folder deleted: $p" 'OK'
        } catch {
            Write-S5Log "Edge folder delete on reboot: $p" 'WARN'
        }
    }
    if (-not (Test-Path 'HKLM:\SOFTWARE\Policies\Microsoft\EdgeUpdate')) {
        New-Item -Path 'HKLM:\SOFTWARE\Policies\Microsoft\EdgeUpdate' -Force | Out-Null
    }
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\EdgeUpdate' -Name 'InstallDefault' -Value 0 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\EdgeUpdate' -Name 'UpdateDefault' -Value 0 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\EdgeUpdate' -Name 'Install{F3A4FCB2-B4C3-4F55-94F8-5C2B2AFDCE6B}' -Value 0 -Backup -ErrorAction SilentlyContinue
    Write-S5Log 'Edge annihilate complete — reboot; msedge should not return' 'WARN'
}
