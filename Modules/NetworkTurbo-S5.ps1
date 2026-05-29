$script:Root = $global:S5Root

function Invoke-S5NetworkTurbo {
    Write-S5Log '=== Network TURBO ===' 'WARN'
    Invoke-S5Tweak -TweakId '5s-network-esports-pack' -ErrorAction SilentlyContinue | Out-Null
    foreach ($id in @(
        'network-gaming-full-pack', 'network-dns-cloudflare', 'network-dns-prefetch-off',
        'network-disable-ipv6-tunneling', 'delivery-optimization-upload-off',
        'mmcss-network-throttle-off', '5s-latency-pack'
    )) {
        Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
    }
    netsh int tcp set supplemental internet congestionprovider=ctcp 2>$null | Out-Null
    Set-S5Reg -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' -Name 'NetworkThrottlingIndex' -Value 0xffffffff -Backup -ErrorAction SilentlyContinue
    Write-S5Log 'Network TURBO applied — Ethernet recommended for ranked play' 'OK'
}
