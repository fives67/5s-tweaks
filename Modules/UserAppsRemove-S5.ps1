function Invoke-S5UserSelectedAppRemovals {
    $path = Join-Path $script:Root 'Config\review-apps-selection.json'
    if (-not (Test-Path $path)) { return }

    try {
        $doc = Get-Content $path -Raw | ConvertFrom-Json
        if (-not $doc.active) {
            Write-S5Log 'App removal: using default bloat list only' 'INFO'
            return
        }
        $remove = @($doc.removeDisplayNames)
        if ($remove.Count -eq 0) { return }

        Write-S5Log "=== User app removal: $($remove.Count) selected ===" 'WARN'

        foreach ($displayName in $remove) {
            if ([string]::IsNullOrWhiteSpace($displayName)) { continue }
            if (-not (Test-S5SafeToUninstallProgram -DisplayName $displayName)) {
                Write-S5Log "Protected (skipped): $displayName" 'INFO'
                continue
            }
            if (Test-S5KeepPackage -PackageName $displayName) {
                Write-S5Log "On keep list (skipped): $displayName" 'INFO'
                continue
            }

            $apps = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
                'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*' -ErrorAction SilentlyContinue |
                Where-Object { $_.DisplayName -eq $displayName }

            foreach ($app in $apps) {
                $uninstall = $app.UninstallString
                if ([string]::IsNullOrWhiteSpace($uninstall)) { continue }
                Write-S5Log "User remove: $displayName" 'WARN'
                if ($uninstall -match 'msiexec') {
                    Start-Process 'msiexec.exe' -ArgumentList '/x', $app.PSChildName, '/qn', '/norestart' -Wait -NoNewWindow -ErrorAction SilentlyContinue
                } else {
                    Start-Process 'cmd.exe' -ArgumentList '/c', "`"$uninstall`" /quiet /norestart" -Wait -NoNewWindow -ErrorAction SilentlyContinue
                }
            }

            Get-AppxPackage -AllUsers -ErrorAction SilentlyContinue | Where-Object {
                $_.Name -like "*$displayName*" -or $_.DisplayName -like "*$displayName*"
            } | ForEach-Object {
                if (Test-S5KeepPackage -PackageName $_.Name) { return }
                try {
                    Remove-AppxPackage -Package $_.PackageFullName -AllUsers -ErrorAction Stop
                    Write-S5Log "Removed Appx: $($_.Name)" 'OK'
                } catch { }
            }
        }
        Write-S5Log 'User-selected app removal finished' 'OK'
    } catch {
        Write-S5Log "User app removal error: $_" 'WARN'
    }
}
