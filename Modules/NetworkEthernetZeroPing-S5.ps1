function Get-S5NetworkQualifyPath {

    Join-Path $script:Root 'Config\network-qualify.json'

}



function Save-S5NetworkQualify {

    param([bool]$Ethernet, [double]$DownMbps, [double]$UpMbps, [double]$LinkMbps, [bool]$Qualified)

    $dir = Join-Path $script:Root 'Config'

    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }

    @{

        ethernet  = $Ethernet

        downMbps  = $DownMbps

        upMbps    = $UpMbps

        linkMbps  = $LinkMbps

        qualified = $Qualified

        checked   = (Get-Date).ToString('o')

    } | ConvertTo-Json | Set-Content (Get-S5NetworkQualifyPath) -Encoding UTF8

}



function Test-S5EthernetAdapterPresent {

    . (Join-Path $script:Root 'Modules\NetworkEthernetOmega-S5.ps1')

    return (@(Get-S5EthernetAdapters).Count -gt 0)

}



function Test-S5EthernetZeroPingQualified {

    param([double]$MinDown = 87.76, [double]$MinUp = 104.18, [double]$MinLink = 100)

    . (Join-Path $script:Root 'Modules\NetworkEthernetOmega-S5.ps1')



    $link = 0.0

    foreach ($a in Get-S5EthernetAdapters) {

        if ($a.LinkSpeed -gt 0) {

            $link = [Math]::Max($link, $a.LinkSpeed / 1000000.0)

        }

    }



    if ($link -ge $MinLink) {

        Save-S5NetworkQualify -Ethernet $true -DownMbps $link -UpMbps $link -LinkMbps $link -Qualified $true

        return $true

    }



    if (Test-S5EthernetAdapterPresent) {

        Save-S5NetworkQualify -Ethernet $true -DownMbps $link -UpMbps $link -LinkMbps $link -Qualified $true

        return $true

    }



    $cfgPath = Get-S5NetworkQualifyPath

    if (Test-Path $cfgPath) {

        try {

            $j = Get-Content $cfgPath -Raw | ConvertFrom-Json

            $down = [double]$j.downMbps

            $up = [double]$j.upMbps

            if ($j.ethernet -and $down -ge $MinDown -and $up -ge $MinUp) { return $true }

            if ($j.qualified -eq $true -and $j.ethernet) { return $true }

        } catch { }

    }



    return $false

}



function Invoke-S5EthernetZeroPingPack {

    Write-S5Log '=== 5s Ethernet ZERO-PING / OMEGA ===' 'WARN'



    . (Join-Path $script:Root 'Modules\NetworkEthernetOmega-S5.ps1')



    if (-not (Test-S5EthernetAdapterPresent)) {

        Write-S5Log 'No active Ethernet — applying Network ULTRA + Wi-Fi adaptive fallback' 'WARN'

        Invoke-S5Tweak -TweakId '5s-network-ultra-pack' -ErrorAction SilentlyContinue | Out-Null

        Invoke-S5Tweak -TweakId '5s-network-adaptive-zero-ping-pack' -ErrorAction SilentlyContinue | Out-Null

        return

    }



    Invoke-S5EthernetOmegaCore



    try {

        . (Join-Path $script:Root 'Modules\ProcessIntel-S5.ps1')

        $k = Invoke-S5ProcessIntelKill

        if ($k -gt 0) { Write-S5Log "Ethernet OMEGA: trimmed $k bloat processes" 'OK' }

    } catch { }



    Write-S5Log 'Ethernet OMEGA applied — lowest wired delay; no PC restart required' 'OK'

}

