$script:Root = $global:S5Root

function Invoke-S5SystemPolish {
    Write-S5Log '=== System polish ===' 'OK'
    foreach ($id in @(
        'visual-performance-pack', 'disable-transparency-effects', 'startup-trim-pack',
        '5s-session-hygiene-pack', '5s-feel-prime-pack', 'process-priority-separation-on',
        'notifications-toast-off', 'focus-assist-always-off', 'usb-selective-suspend-off'
    )) {
        Invoke-S5Tweak -TweakId $id -ErrorAction SilentlyContinue | Out-Null
    }
    Write-S5Log 'System polish done' 'OK'
}
