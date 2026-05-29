function Invoke-S5CameraOff {
    Write-S5Log '=== CAMERA OFF (no webcam processes) ===' 'WARN'
    foreach ($svc in @('FrameServer', 'FrameServerMonitor', 'CaptureService', 'RtkCameraService', 'RtkCamS')) {
        Disable-S5Service -Name $svc
    }
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy' -Name 'LetAppsAccessCamera' -Value 2 -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\webcam' -Name 'Value' -Value 'Deny' -Backup -ErrorAction SilentlyContinue
    Set-S5Reg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\webcam' -Name 'Value' -Value 'Deny' -Backup -ErrorAction SilentlyContinue
    foreach ($pkg in Get-AppxPackage -AllUsers -ErrorAction SilentlyContinue | Where-Object { $_.Name -like 'Microsoft.WindowsCamera*' }) {
        try {
            Remove-AppxPackage -Package $pkg.PackageFullName -AllUsers -ErrorAction SilentlyContinue
            Write-S5Log "Camera Appx removed: $($pkg.Name)" 'OK'
        } catch { }
    }
    foreach ($n in @('WindowsCamera', 'Camera', 'CameraApp', 'Microsoft.Windows.Camera')) {
        Get-Process -Name $n -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    }
    Write-S5Log 'Camera disabled — reboot recommended' 'OK'
}
