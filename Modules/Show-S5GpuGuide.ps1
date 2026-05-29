$script:Root = $global:S5Root

function Get-S5GpuGuideImagePath {
    param([string]$FileName)
    foreach ($root in @(
        (Join-Path $script:Root 'Assets\GpuGuides'),
        (Join-Path $script:Root 'Assets')
    )) {
        $p = Join-Path $root $FileName
        if (Test-Path -LiteralPath $p) { return $p }
    }
    return $null
}

function Show-S5GpuGuideWindow {
    param(
        [ValidateSet('Intel', 'Amd', 'Nvidia')]
        [string]$Vendor = 'Intel',
        [switch]$ShowAmdTweaksButton
    )

    Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

    $win = New-Object System.Windows.Window
    $win.Title = "5s Tweaks — $Vendor GPU guide"
    $win.Width = 920
    $win.Height = 780
    $win.WindowStartupLocation = 'CenterScreen'
    $win.Background = [System.Windows.Media.Brush]::Parse('#0C100E')

    $dock = New-Object System.Windows.Controls.DockPanel
    $dock.Margin = '16'

    $header = New-Object System.Windows.Controls.TextBlock
    $header.Text = switch ($Vendor) {
        'Intel' { 'Intel — match these settings in HD Graphics / Graphics Command Center' }
        'Amd'   { 'AMD — Adrenalin settings (then run AMD TWEAKS below for registry)' }
        default { 'GPU guide' }
    }
    $header.Foreground = [System.Windows.Media.Brush]::Parse('#EEF8F0')
    $header.TextWrapping = 'Wrap'
    $header.FontSize = 14
    $header.Margin = '0,0,0,12'
    [void][System.Windows.Controls.DockPanel]::SetDock($header, 'Top')
    [void]$dock.Children.Add($header)

    if ($Vendor -eq 'Amd') {
        $note = New-Object System.Windows.Controls.TextBlock
        $note.Text = 'Radeon Boost can crash some games — test it. Anti-Lag helps input lag; may cost a few FPS. FreeSync off = less input lag.'
        $note.Foreground = [System.Windows.Media.Brush]::Parse('#8FA396')
        $note.TextWrapping = 'Wrap'
        $note.FontSize = 12
        $note.Margin = '0,0,0,10'
        [void][System.Windows.Controls.DockPanel]::SetDock($note, 'Top')
        [void]$dock.Children.Add($note)
    }

    if ($ShowAmdTweaksButton -or $Vendor -eq 'Amd') {
        $btnRow = New-Object System.Windows.Controls.StackPanel
        $btnRow.Orientation = 'Horizontal'
        $btnRow.Margin = '0,0,0,12'
        [void][System.Windows.Controls.DockPanel]::SetDock($btnRow, 'Top')

        $btnAmd = New-Object System.Windows.Controls.Button
        $btnAmd.Content = 'AMD TWEAKS — apply registry now'
        $btnAmd.Padding = '16,10'
        $btnAmd.FontWeight = 'Bold'
        $btnAmd.Background = [System.Windows.Media.Brush]::Parse('#22C55E')
        $btnAmd.Foreground = [System.Windows.Media.Brush]::Parse('#061008')
        $btnAmd.BorderThickness = 0
        $btnAmd.Cursor = 'Hand'
        $btnAmd.Add_Click({
            try {
                . (Join-Path $script:Root 'Modules\GpuAmd-S5.ps1')
                Invoke-S5GpuAmdTweaks
                [System.Windows.MessageBox]::Show('AMD registry tweaks applied. Reboot if anything looks off.', '5s Tweaks', 'OK', 'Information') | Out-Null
            } catch {
                [System.Windows.MessageBox]::Show("AMD tweaks failed: $_", '5s Tweaks', 'OK', 'Warning') | Out-Null
            }
        })
        [void]$btnRow.Children.Add($btnAmd)
        [void]$dock.Children.Add($btnRow)
    }

    $scroll = New-Object System.Windows.Controls.ScrollViewer
    $scroll.VerticalScrollBarVisibility = 'Auto'
    [void][System.Windows.Controls.DockPanel]::SetDock($scroll, 'Top')

    $stack = New-Object System.Windows.Controls.StackPanel

    $images = switch ($Vendor) {
        'Intel' { @('intel-01-hd-control-panel.png', 'intel-02-command-center.png') }
        'Amd'   { @('amd-01-advanced.png', 'amd-02-radeon-features.png', 'amd-03-display-options.png') }
        default { @() }
    }

    $step = 1
    foreach ($img in $images) {
        $path = Get-S5GpuGuideImagePath $img
        $cap = New-Object System.Windows.Controls.TextBlock
        $cap.Text = "Step $step"
        $cap.Foreground = [System.Windows.Media.Brush]::Parse('#4ADE80')
        $cap.FontWeight = 'Bold'
        $cap.Margin = '0,12,0,6'
        [void]$stack.Children.Add($cap)

        if ($path) {
            $bmp = New-Object System.Windows.Media.Imaging.BitmapImage
            $bmp.BeginInit()
            $bmp.UriSource = [Uri]((Resolve-Path -LiteralPath $path).Path)
            $bmp.CacheOption = 'OnLoad'
            $bmp.EndInit()
            $imgCtrl = New-Object System.Windows.Controls.Image
            $imgCtrl.Source = $bmp
            $imgCtrl.Stretch = 'Uniform'
            $imgCtrl.MaxWidth = 860
            $imgCtrl.Margin = '0,0,0,8'
            [void]$stack.Children.Add($imgCtrl)
        } else {
            $miss = New-Object System.Windows.Controls.TextBlock
            $miss.Text = "Missing: $img (add to Assets\GpuGuides)"
            $miss.Foreground = [System.Windows.Media.Brush]::Parse('#F87171')
            [void]$stack.Children.Add($miss)
        }
        $step++
    }

    $credit = New-Object System.Windows.Controls.TextBlock
    $credit.Text = 'Screenshot reference: howtogeek.com (Intel HD panel)'
    $credit.FontSize = 10
    $credit.Foreground = [System.Windows.Media.Brush]::Parse('#5C6F64')
    $credit.Margin = '0,16,0,0'
    [void]$stack.Children.Add($credit)

    $scroll.Content = $stack
    [void]$dock.Children.Add($scroll)

    $close = New-Object System.Windows.Controls.Button
    $close.Content = 'Close'
    $close.Margin = '0,12,0,0'
    $close.Padding = '12,8'
    $close.HorizontalAlignment = 'Right'
    [void][System.Windows.Controls.DockPanel]::SetDock($close, 'Bottom')
    $close.Add_Click({ $win.Close() })
    [void]$dock.Children.Add($close)

    $win.Content = $dock
    [void]$win.ShowDialog()
}

function Show-S5IntelGpuGuide { Show-S5GpuGuideWindow -Vendor Intel }
function Show-S5AmdGpuGuide { Show-S5GpuGuideWindow -Vendor Amd -ShowAmdTweaksButton }
