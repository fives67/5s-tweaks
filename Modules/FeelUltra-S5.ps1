$script:Root = $global:S5Root

function Invoke-S5FeelUltra {
    Write-S5Log 'Feel Ultra pack' 'INFO'

    . (Join-Path $script:Root 'Modules\FeelPrime-S5.ps1')
    Invoke-S5FeelPrime

    $extra = @(
        'fullscreen-optimizations-disable', 'windowed-games-optimization',
        '5s-input-omega-pack', '5s-desktop-snappy-pack',
        '5s-network-insane-pack', 'processor-performance-boost',
        'mmcss-games-scheduling-high', 'power-throttling-off'
    )
    foreach ($id in $extra) {
        Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
    }

    try {
        Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management' -Name 'LargeSystemCache' -Value 0 -Backup
        Set-S5Reg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management' -Name 'DisablePagingExecutive' -Value 1 -Backup
    } catch { }

    Write-S5Log 'Feel Ultra done — reboot once for max feel' 'OK'
}
