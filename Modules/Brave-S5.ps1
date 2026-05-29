$script:Root = $global:S5Root

function Invoke-S5SetBraveDefaultBrowser {
    $bravePaths = @(
        "${env:ProgramFiles}\BraveSoftware\Brave-Browser\Application\brave.exe",
        "${env:ProgramFiles(x86)}\BraveSoftware\Brave-Browser\Application\brave.exe",
        "$env:LOCALAPPDATA\BraveSoftware\Brave-Browser\Application\brave.exe"
    )
    $brave = $bravePaths | Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $brave) {
        Write-S5Log 'Install Brave from brave.com/download then run again' 'WARN'
        Start-Process 'https://brave.com/download/' -ErrorAction SilentlyContinue
        return $false
    }

    cmd /c "assoc .html=BraveHTML" 2>$null | Out-Null
    cmd /c "assoc .htm=BraveHTML" 2>$null | Out-Null
    cmd /c "assoc http=BraveURL" 2>$null | Out-Null
    cmd /c "assoc https=BraveURL" 2>$null | Out-Null
    cmd /c "ftype BraveHTML=`"$brave`" --single-argument -- `%1`" 2>$null | Out-Null
    cmd /c "ftype BraveURL=`"$brave`" -- `%1`" 2>$null | Out-Null

    $cap = 'HKCU:\Software\RegisteredApplications'
    if (-not (Test-Path $cap)) { New-Item -Path $cap -Force | Out-Null }
    Set-ItemProperty -Path $cap -Name 'Brave' -Value "Software\Clients\StartMenuInternet\Brave\Capabilities" -ErrorAction SilentlyContinue

    Write-S5Log 'Brave set as default handler (.html, http, https)' 'OK'
    Start-Process 'ms-settings:defaultapps?uri=ms-settings:defaultapps' -ErrorAction SilentlyContinue
    return $true
}

function Invoke-S5BravePrepare {  $bravePaths = @(
    "${env:ProgramFiles}\BraveSoftware\Brave-Browser\Application\brave.exe",
    "${env:ProgramFiles(x86)}\BraveSoftware\Brave-Browser\Application\brave.exe",
    "$env:LOCALAPPDATA\BraveSoftware\Brave-Browser\Application\brave.exe"
  )
  $brave = $bravePaths | Where-Object { Test-Path $_ } | Select-Object -First 1

  if (-not $brave) {
    Write-S5Log 'Brave not installed yet — open the in-app「Switch to Brave」guide and install first' 'WARN'
    Start-Process 'https://brave.com/download/' -ErrorAction SilentlyContinue
    return $false
  }

  
  $progId = 'BraveHTML'
  $hash = Get-ItemProperty 'HKLM:\SOFTWARE\RegisteredApplications' -ErrorAction SilentlyContinue
  cmd /c "assoc .html=BraveHTML" 2>$null | Out-Null
  cmd /c "ftype BraveHTML=`"$brave`" --single-argument -- `%1`" 2>$null | Out-Null

  Start-Process 'ms-settings:defaultapps' -ErrorAction SilentlyContinue
  Write-S5Log 'Opened Settings → Default apps — set Brave for Web link, .htm, .html, HTTP, HTTPS' 'INFO'

  $run = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
  Remove-ItemProperty -Path $run -Name 'MicrosoftEdgeAutoLaunch' -ErrorAction SilentlyContinue
  Remove-ItemProperty -Path $run -Name 'Microsoft Edge Update' -ErrorAction SilentlyContinue
  Get-Process msedge -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
  Write-S5Log 'Edge auto-start removed; background Edge processes stopped (saves RAM + process count)'

  Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' -Name 'StartupBoostEnabled' -Value 0 -Backup -ErrorAction SilentlyContinue
  Set-S5Reg -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' -Name 'BackgroundModeEnabled' -Value 0 -Backup -ErrorAction SilentlyContinue
  Write-S5Log "Brave ready at: $brave — fewer background processes than heavy Chrome/Edge profiles" 'OK'
  return $true
}

function Install-S5BraveWinget {
  winget install Brave.Brave --accept-package-agreements --accept-source-agreements 2>$null | Out-Null
  if ($LASTEXITCODE -eq 0) { Write-S5Log 'Brave installed via winget' 'OK' } else { Write-S5Log 'winget Brave install failed — use brave.com/download' 'WARN' }
}
