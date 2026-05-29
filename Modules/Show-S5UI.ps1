$script:Root = $global:S5Root
$script:DataRoot = $global:S5DataRoot

function Get-S5UiElement {
    param($Window, [string]$Name)
    if (-not $Window) { return $null }
    $el = $Window.FindName($Name)
    if (-not $el) { Write-Warning "UI element not found: $Name" }
    return $el
}

function Set-S5UiText {
    param($Element, [string]$Text)
    if (-not $Element) { return }
    if ($Element -is [System.Windows.Controls.TextBlock]) { $Element.Text = $Text }
    elseif ($Element -is [System.Windows.Controls.TextBox]) {
        if ($Element.IsReadOnly) { $Element.AppendText("$Text`r`n"); $Element.ScrollToEnd() }
        else { $Element.Text = $Text }
    }
    elseif ($Element.PSObject.Properties['Text']) { $Element.Text = $Text }
    elseif ($Element.PSObject.Properties['Content']) { $Element.Content = $Text }
}

function Start-S5UI {
    Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

    $xamlPath = Join-Path $script:Root 'UI\MainWindow.xaml'
    if (-not (Test-Path $xamlPath)) { throw "UI not found: $xamlPath" }

    $xaml = Get-Content -Path $xamlPath -Raw -Encoding UTF8
    $reader = [System.Xml.XmlReader]::Create([System.IO.StringReader]$xaml)
    $window = [Windows.Markup.XamlReader]::Load($reader)
    $reader.Close()

    $script:TxtLog = Get-S5UiElement $window 'TxtLog'
    $script:TxtSearch = Get-S5UiElement $window 'TxtSearch'
    $script:CmbCategory = Get-S5UiElement $window 'CmbCategory'
    $script:CmbRisk = Get-S5UiElement $window 'CmbRisk'
    $script:LstSidebar = Get-S5UiElement $window 'LstSidebar'
    $script:TweakPanel = Get-S5UiElement $window 'TweakPanel'
    $script:ProgressApply = Get-S5UiElement $window 'ProgressApply'
    $script:TxtProgress = Get-S5UiElement $window 'TxtProgress'
    $script:TxtSelectedCount = Get-S5UiElement $window 'TxtSelectedCount'
    $script:ChkRestorePoint = Get-S5UiElement $window 'ChkRestorePoint'
    $script:ChkRestartOnExit = Get-S5UiElement $window 'ChkRestartOnExit'
    $script:TxtFormFactor = Get-S5UiElement $window 'TxtFormFactor'
    $script:TxtCpu = Get-S5UiElement $window 'TxtCpu'
    $script:TxtGpu = Get-S5UiElement $window 'TxtGpu'
    $script:TxtSystemInfo = Get-S5UiElement $window 'TxtSystemInfo'
    $script:TxtRecommended = Get-S5UiElement $window 'TxtRecommended'
    $script:TxtProcessCount = Get-S5UiElement $window 'TxtProcessCount'
    $script:TxtVersion = Get-S5UiElement $window 'TxtVersion'
    $scanTransform = Get-S5UiElement $window 'ScanTransform'
    $shimmerTransform = Get-S5UiElement $window 'ShimmerTransform'

    if ($script:TxtVersion) { Set-S5UiText $script:TxtVersion " $(Get-S5VersionDisplay)" }

    $script:LogCallback = {
        param($line)
        if (-not $script:TxtLog) { return }
        $script:TxtLog.Dispatcher.BeginInvoke([action]{
            $script:TxtLog.AppendText("$line`r`n")
            $script:TxtLog.ScrollToEnd()
        }) | Out-Null
    }
    $script:ProgressCallback = {
        param($pct, $id)
        if (-not $script:ProgressApply) { return }
        $script:ProgressApply.Dispatcher.BeginInvoke([action]{
            $script:ProgressApply.Value = [math]::Min(100, [math]::Round($pct * 100))
            if ($script:TxtProgress) { $script:TxtProgress.Text = "Applying: $id" }
        }) | Out-Null
    }
    $script:S5UiProcessCallback = {
        param($before, $after)
        if ($script:TxtProcessCount) {
            $script:TxtProcessCount.Dispatcher.BeginInvoke([action]{
                Set-S5UiText $script:TxtProcessCount "Processes: $before → $after (not a fixed target)"
            }) | Out-Null
        }
    }

    $script:SelectedIds = @{}
    $script:CatalogAll = @(Get-S5TweakCatalog)
    $script:CatalogFiltered = @()
    $script:SystemProfile = $null
    $script:SidebarCategory = '(All Categories)'
    $script:PendingRebootIds = @()
    $script:LastApplyNeedsReboot = $false

    function Write-S5UiLog { param([string]$Line); if ($script:LogCallback) { & $script:LogCallback $Line } }

    function Update-S5RestartCheckboxStyle {
        if (-not $script:ChkRestartOnExit) { return }
        if ($script:ChkRestartOnExit.IsChecked) {
            $script:ChkRestartOnExit.Foreground = [System.Windows.Media.Brushes]::White
            $script:ChkRestartOnExit.Background = [System.Windows.Media.Brush]::Parse('#2D6A4F')
            $script:ChkRestartOnExit.Padding = '8,4'
        } else {
            $script:ChkRestartOnExit.Foreground = [System.Windows.Media.Brush]::Parse('#1A1D21')
            $script:ChkRestartOnExit.Background = [System.Windows.Media.Brushes]::Transparent
            $script:ChkRestartOnExit.Padding = '0'
        }
    }

    function Get-S5RiskBrush {
        param([string]$Risk)
        switch ($Risk) {
            'Safe' { return '#3D6B4F' }
            'Moderate' { return '#B8860B' }
            'Advanced' { return '#C0392B' }
            default { return '#6B7280' }
        }
    }

    function Update-S5SelectedCount {
        $n = @($script:SelectedIds.GetEnumerator() | Where-Object { $_.Value }).Count
        Set-S5UiText $script:TxtSelectedCount "$n selected"
    }

    function New-S5TweakRow {
        param($Tweak)
        $border = New-Object System.Windows.Controls.Border
        $border.Margin = '0,0,0,6'
        $border.Padding = '12,10'
        $border.Background = '#FAFBFC'
        $border.BorderBrush = '#E5E7EB'
        $border.BorderThickness = '1'
        $border.CornerRadius = '6'
        $border.Tag = $Tweak.id

        $grid = New-Object System.Windows.Controls.Grid
        foreach ($w in @('Auto', '*', 'Auto')) {
            $c = New-Object System.Windows.Controls.ColumnDefinition
            $c.Width = $w
            [void]$grid.ColumnDefinitions.Add($c)
        }

        $chk = New-Object System.Windows.Controls.CheckBox
        $chk.Margin = '0,2,12,0'
        $chk.Tag = $Tweak.id
        $chk.IsChecked = [bool]$script:SelectedIds[$Tweak.id]
        $chk.Add_Checked({ $script:SelectedIds[$this.Tag] = $true; Update-S5SelectedCount })
        $chk.Add_Unchecked({ $script:SelectedIds[$this.Tag] = $false; Update-S5SelectedCount })
        [void][System.Windows.Controls.Grid]::SetColumn($chk, 0)
        [void]$grid.Children.Add($chk)

        $stack = New-Object System.Windows.Controls.StackPanel
        [void][System.Windows.Controls.Grid]::SetColumn($stack, 1)

        $titleRow = New-Object System.Windows.Controls.StackPanel
        $titleRow.Orientation = 'Horizontal'
        $nameTb = New-Object System.Windows.Controls.TextBlock
        $nameTb.Text = $Tweak.name
        $nameTb.FontWeight = 'SemiBold'
        $nameTb.Foreground = '#1A1D21'
        $nameTb.FontSize = 13
        [void]$titleRow.Children.Add($nameTb)

        $riskTb = New-Object System.Windows.Controls.TextBlock
        $riskTb.Text = "  [$($Tweak.risk)]"
        $riskTb.Foreground = (Get-S5RiskBrush $Tweak.risk)
        $riskTb.FontSize = 10
        [void]$titleRow.Children.Add($riskTb)

        if ($Tweak.requiresReboot -eq $true) {
            $rb = New-Object System.Windows.Controls.TextBlock
            $rb.Text = '  [reboot]'
            $rb.Foreground = '#C0392B'
            $rb.FontSize = 9
            [void]$titleRow.Children.Add($rb)
        }
        [void]$stack.Children.Add($titleRow)

        $desc = New-Object System.Windows.Controls.TextBlock
        $desc.Text = $Tweak.description
        $desc.TextWrapping = 'Wrap'
        $desc.Foreground = '#6B7280'
        $desc.FontSize = 11
        $desc.Margin = '0,4,0,0'
        [void]$stack.Children.Add($desc)

        $meta = New-Object System.Windows.Controls.TextBlock
        $meta.Text = "$($Tweak.category) | $($Tweak.id)"
        $meta.Foreground = '#9CA3AF'
        $meta.FontSize = 9
        $meta.Margin = '0,4,0,0'
        [void]$stack.Children.Add($meta)
        [void]$grid.Children.Add($stack)

        $applyBtn = New-Object System.Windows.Controls.Button
        $applyBtn.Content = 'Apply'
        $applyBtn.Tag = $Tweak.id
        $applyBtn.Margin = '8,0,0,0'
        $applyBtn.Padding = '12,5'
        $applyBtn.Background = '#FFFFFF'
        $applyBtn.Foreground = '#3D6B4F'
        $applyBtn.BorderBrush = '#3D6B4F'
        $applyBtn.BorderThickness = '1'
        $applyBtn.Cursor = 'Hand'
        $applyBtn.Add_Click({
            $tid = [string]$this.Tag
            Write-S5UiLog "=== Apply: $tid ==="
            try {
                if ($script:ChkRestorePoint -and $script:ChkRestorePoint.IsChecked -and $tid -ne 'restore-point') {
                    Invoke-S5Tweak -TweakId 'restore-point' | Out-Null
                }
                Invoke-S5Tweak -TweakId $tid | Out-Null
                if (Test-S5RequiresReboot -TweakId $tid) {
                    $script:LastApplyNeedsReboot = $true
                    if ($tid -notin $script:PendingRebootIds) { $script:PendingRebootIds += $tid }
                }
                Write-S5UiLog "[OK] $tid"
            } catch {
                Write-S5UiLog "[ERROR] $tid : $_"
            }
        })
        [void][System.Windows.Controls.Grid]::SetColumn($applyBtn, 2)
        [void]$grid.Children.Add($applyBtn)

        $border.Child = $grid
        return $border
    }

    function Refresh-S5TweakList {
        if (-not $script:TweakPanel) { return }
        $search = if ($script:TxtSearch) { $script:TxtSearch.Text.Trim().ToLower() } else { '' }
        $cat = if ($script:CmbCategory) { $script:CmbCategory.SelectedItem } else { $null }
        $risk = if ($script:CmbRisk) { $script:CmbRisk.SelectedItem } else { $null }

        $script:TweakPanel.Children.Clear()
        foreach ($t in $script:CatalogFiltered) {
            if ($search -and $t.name.ToLower() -notmatch $search -and $t.description.ToLower() -notmatch $search -and $t.id.ToLower() -notmatch $search) { continue }
            if ($cat -and $cat -ne '(All Categories)' -and $t.category -ne $cat) { continue }
            if ($script:SidebarCategory -and $script:SidebarCategory -ne '(All Categories)' -and $t.category -ne $script:SidebarCategory) { continue }
            if ($risk -and $risk -ne '(All Risks)' -and $t.risk -ne $risk) { continue }
            [void]$script:TweakPanel.Children.Add((New-S5TweakRow -Tweak $t))
        }
        Update-S5SelectedCount
    }

    function Set-S5Preset {
        param([string]$ProfileName)
        $script:SelectedIds = @{}
        $ids = @(Get-S5ProfileTweakIdsExtended -Catalog $script:CatalogAll -ProfileName $ProfileName -SystemProfile $script:SystemProfile)
        if ($ProfileName -eq 'Insane') {
            $rec = if ($script:SystemProfile.IsLaptop) { 'LaptopPerformance' } else { 'DesktopMaxFPS' }
            $ids += @(Get-S5ProfileTweakIdsExtended -Catalog $script:CatalogAll -ProfileName $rec -SystemProfile $script:SystemProfile)
            $ids = @($ids | Select-Object -Unique)
        }
        foreach ($id in $ids) { $script:SelectedIds[$id] = $true }
        Refresh-S5TweakList
        Write-S5UiLog "[Preset] $ProfileName — $($ids.Count) tweaks selected"
    }

    function Set-S5GamePreset {
        param([string]$GameName)
        $script:SelectedIds = @{}
        $ids = @(Get-S5GamePresetIds -GameName $GameName)
        foreach ($id in $ids) { $script:SelectedIds[$id] = $true }
        Refresh-S5TweakList
        $path = Join-Path $script:DataRoot 'game-presets.json'
        $doc = Get-Content $path -Raw | ConvertFrom-Json
        $info = $doc.presets | Where-Object { $_.name -eq $GameName } | Select-Object -First 1
        Write-S5UiLog "[Game] $GameName — $($ids.Count) tweaks. $($info.description)"
    }

    function Invoke-S5SystemScan {
        $script:SystemProfile = Get-S5SystemProfile
        $p = $script:SystemProfile
        $proc = Get-S5ProcessCount
        Set-S5UiText $script:TxtFormFactor "$($p.FormFactor) | $($p.RamGb) GB RAM"
        Set-S5UiText $script:TxtCpu $p.CpuName
        Set-S5UiText $script:TxtGpu "$($p.GpuName) [$($p.GpuVendor)]"
        Set-S5UiText $script:TxtSystemInfo "$($p.OsName) | Build $($p.OsBuild) | Tier: $($p.PerformanceTier)"
        Set-S5UiText $script:TxtRecommended "Suggested: $($p.SuggestedProfile) ($($p.Cores)c/$($p.Threads)t)"
        Set-S5UiText $script:TxtProcessCount "Processes: $proc (baseline)"
        $script:CatalogFiltered = @(Get-S5TweaksForSystem -Catalog $script:CatalogAll -Profile $p)
        Write-S5UiLog "[Scan] $($p.FormFactor) | $($p.RamGb) GB | GPU $($p.GpuVendor) | $proc processes"
    }

    function Show-S5RebootConfirmDialog {
        param([string[]]$Ids)
        $rebootIds = @($Ids | Where-Object { Test-S5RequiresReboot -TweakId $_ })
        if ($rebootIds.Count -eq 0) { return $true }
        $msg = "These tweaks recommend a reboot after apply:`n`n$($rebootIds -join "`n")`n`nContinue?"
        $r = [System.Windows.MessageBox]::Show($msg, '5s Tweaks — Reboot', 'YesNo', 'Question')
        return ($r -eq 'Yes')
    }

    function Invoke-S5ApplySelectedAsync {
        param([string[]]$Ids, [bool]$CreateRestorePoint)
        $btnApply = Get-S5UiElement $window 'BtnApply'
        if ($btnApply) { $btnApply.IsEnabled = $false }
        if ($script:ProgressApply) { $script:ProgressApply.Value = 0 }
        Set-S5UiText $script:TxtProgress 'Working...'
        Write-S5UiLog "=== Apply ($($Ids.Count) tweaks) ==="

        $runspace = [runspacefactory]::CreateRunspace()
        $runspace.Open()
        $runspace.SessionStateProxy.SetVariable('S5Root', $global:S5Root)
        $runspace.SessionStateProxy.SetVariable('S5DataRoot', $global:S5DataRoot)
        $runspace.SessionStateProxy.SetVariable('TweakIds', $Ids)
        $runspace.SessionStateProxy.SetVariable('CreateRestorePoint', $CreateRestorePoint)

        $ps = [powershell]::Create()
        $ps.Runspace = $runspace
        [void]$ps.AddScript({
            $global:S5Root = $S5Root
            $global:S5DataRoot = $S5DataRoot
            . (Join-Path $global:S5Root 'Modules\S5-Common.ps1')
            . (Join-Path $global:S5Root 'Modules\Crypto-S5.ps1')
            . (Join-Path $global:S5Root 'Modules\SystemDetect.ps1')
            . (Join-Path $global:S5Root 'Modules\TweakCatalog.ps1')
            . (Join-Path $global:S5Root 'Modules\TweaksEngine.ps1')
            $script:LogCallback = { param($line) Write-Output $line }
            $script:ProgressCallback = { param($pct, $id) Write-Output "PROGRESS|$pct|$id" }
            $reboot = Invoke-S5ApplyTweaks -TweakIds $TweakIds -CreateRestorePoint:$CreateRestorePoint
            return ($reboot -join ',')
        })

        $async = $ps.BeginInvoke()
        $poll = New-Object System.Windows.Threading.DispatcherTimer
        $poll.Interval = [TimeSpan]::FromMilliseconds(150)
        $poll.Add_Tick({
            while ($ps.Streams.Information.Count -gt 0) { }
            if (-not $async.IsCompleted) { return }
            $poll.Stop()
            try {
                $result = $ps.EndInvoke($async)
                foreach ($item in $result) {
                    if ($item -is [string] -and $item -like 'PROGRESS|*') {
                        $p = $item.Split('|')
                        if ($script:ProgressCallback) { & $script:ProgressCallback ([double]$p[1]) $p[2] }
                    }
                }
                $script:PendingRebootIds = @($script:S5AppliedRebootTweaks)
                $script:LastApplyNeedsReboot = ($script:PendingRebootIds.Count -gt 0)
                if ($script:ProgressApply) { $script:ProgressApply.Value = 100 }
                Set-S5UiText $script:TxtProgress 'Complete'
                $msg = "Applied $($Ids.Count) tweak(s)."
                if ($script:LastApplyNeedsReboot) { $msg += "`nReboot recommended." }
                $msg += "`nBackups: $(Join-Path $script:Root 'Backups')"
                [System.Windows.MessageBox]::Show($msg, '5s Tweaks', 'OK', 'Information') | Out-Null
            } catch {
                Write-S5UiLog "ERROR: $_"
                [System.Windows.MessageBox]::Show("Error: $_", '5s Tweaks', 'OK', 'Error') | Out-Null
            } finally {
                if ($btnApply) { $btnApply.IsEnabled = $true }
                $ps.Dispose()
                $runspace.Close()
                $runspace.Dispose()
            }
        })
        $poll.Start()
    }

    
    function Invoke-S5ApplySelected {
        param([string[]]$Ids, [bool]$CreateRestorePoint)
        $btnApply = Get-S5UiElement $window 'BtnApply'
        if ($btnApply) { $btnApply.IsEnabled = $false }
        if ($script:ProgressApply) { $script:ProgressApply.Value = 0 }
        Set-S5UiText $script:TxtProgress 'Working...'
        Write-S5UiLog "=== Apply ($($Ids.Count) tweaks) ==="
        try {
            $reboot = Invoke-S5ApplyTweaks -TweakIds $Ids -CreateRestorePoint:$CreateRestorePoint
            $script:PendingRebootIds = @($reboot)
            $script:LastApplyNeedsReboot = ($script:PendingRebootIds.Count -gt 0)
            if ($script:ProgressApply) { $script:ProgressApply.Value = 100 }
            Set-S5UiText $script:TxtProgress 'Complete'
            $msg = "Applied $($Ids.Count) tweak(s)."
            if ($script:LastApplyNeedsReboot) { $msg += "`nReboot recommended for: $($script:PendingRebootIds -join ', ')" }
            $msg += "`nBackups: $(Join-Path $script:Root 'Backups')"
            [System.Windows.MessageBox]::Show($msg, '5s Tweaks', 'OK', 'Information') | Out-Null
        } catch {
            Write-S5UiLog "ERROR: $_"
            [System.Windows.MessageBox]::Show("Error: $_", '5s Tweaks', 'OK', 'Error') | Out-Null
        } finally {
            if ($btnApply) { $btnApply.IsEnabled = $true }
        }
    }

    if ($script:CmbCategory) {
        [void]$script:CmbCategory.Items.Add('(All Categories)')
        foreach ($c in (Get-S5Categories -Catalog $script:CatalogAll)) { [void]$script:CmbCategory.Items.Add($c) }
        $script:CmbCategory.SelectedIndex = 0
    }
    if ($script:CmbRisk) {
        [void]$script:CmbRisk.Items.Add('(All Risks)')
        foreach ($r in @('Safe', 'Moderate', 'Advanced')) { [void]$script:CmbRisk.Items.Add($r) }
        $script:CmbRisk.SelectedIndex = 0
    }
    if ($script:LstSidebar) {
        [void]$script:LstSidebar.Items.Add('(All Categories)')
        foreach ($c in (Get-S5Categories -Catalog $script:CatalogAll)) { [void]$script:LstSidebar.Items.Add($c) }
        $script:LstSidebar.SelectedIndex = 0
        $script:LstSidebar.Add_SelectionChanged({
            if ($script:LstSidebar.SelectedItem) {
                $script:SidebarCategory = [string]$script:LstSidebar.SelectedItem
                if ($script:CmbCategory) { $script:CmbCategory.SelectedItem = $script:SidebarCategory }
                Refresh-S5TweakList
            }
        })
    }

    if ($script:TxtSearch) { $script:TxtSearch.Add_TextChanged({ Refresh-S5TweakList }) }
    if ($script:CmbCategory) { $script:CmbCategory.Add_SelectionChanged({ Refresh-S5TweakList }) }
    if ($script:CmbRisk) { $script:CmbRisk.Add_SelectionChanged({ Refresh-S5TweakList }) }

    if ($script:ChkRestartOnExit) {
        Update-S5RestartCheckboxStyle
        $script:ChkRestartOnExit.Add_Checked({ Update-S5RestartCheckboxStyle })
        $script:ChkRestartOnExit.Add_Unchecked({ Update-S5RestartCheckboxStyle })
    }

    if ($scanTransform) {
        $script:scanY = 0.0
        $scanTimer = New-Object System.Windows.Threading.DispatcherTimer
        $scanTimer.Interval = [TimeSpan]::FromMilliseconds(32)
        $scanTimer.Add_Tick({
            $script:scanY += 3
            if ($script:scanY -gt 950) { $script:scanY = -30 }
            $scanTransform.Y = $script:scanY
        })
        $scanTimer.Start()
    }

    if ($shimmerTransform) {
        $script:shimmerX = -80.0
        $shimmerTimer = New-Object System.Windows.Threading.DispatcherTimer
        $shimmerTimer.Interval = [TimeSpan]::FromMilliseconds(40)
        $shimmerTimer.Add_Tick({
            $script:shimmerX += 12
            if ($script:shimmerX -gt 1400) { $script:shimmerX = -80 }
            $shimmerTransform.X = $script:shimmerX
        })
        $shimmerTimer.Start()
    }

    $btnScan = Get-S5UiElement $window 'BtnScan'
    if ($btnScan) { $btnScan.Add_Click({ Invoke-S5SystemScan; Refresh-S5TweakList }) }

    $btnSelectAll = Get-S5UiElement $window 'BtnSelectAll'
    if ($btnSelectAll) { $btnSelectAll.Add_Click({ foreach ($t in $script:CatalogFiltered) { $script:SelectedIds[$t.id] = $true }; Refresh-S5TweakList }) }

    $btnClearAll = Get-S5UiElement $window 'BtnClearAll'
    if ($btnClearAll) { $btnClearAll.Add_Click({ $script:SelectedIds = @{}; Refresh-S5TweakList }) }

    $presetMap = @{
        BtnInsane = 'Insane'; BtnDesktop = 'DesktopMaxFPS'; BtnLaptopPerf = 'LaptopPerformance'
        BtnLaptopQuiet = 'LaptopQuiet'; BtnCompetitive = 'Competitive'; BtnStreamer = 'Streamer'
        BtnMinimal = 'MinimalWindows'; BtnMaxDebloat = 'MaxDebloat'
        BtnLowEnd = 'LowEndPC'; BtnHighEnd = 'HighEndPC'
    }
    foreach ($kv in $presetMap.GetEnumerator()) {
        $btn = Get-S5UiElement $window $kv.Key
        $pn = $kv.Value
        if ($btn) { $btn.Add_Click({ Set-S5Preset $pn }.GetNewClosure()) }
    }

    $gameMap = @{ BtnGameRoblox = 'Roblox'; BtnGameFiveM = 'FiveM'; BtnGameCoD = 'Call of Duty'; BtnGameCS2 = 'Counter-Strike 2' }
    foreach ($kv in $gameMap.GetEnumerator()) {
        $btn = Get-S5UiElement $window $kv.Key
        $gn = $kv.Value
        if ($btn) { $btn.Add_Click({ Set-S5GamePreset $gn }.GetNewClosure()) }
    }

    $btnIntel = Get-S5UiElement $window 'BtnGpuIntelGuide'
    if ($btnIntel) {
        $btnIntel.Add_Click({
            . (Join-Path $script:Root 'Modules\Show-S5GpuGuide.ps1')
            Show-S5IntelGpuGuide
        })
    }
    $btnAmdG = Get-S5UiElement $window 'BtnGpuAmdGuide'
    if ($btnAmdG) {
        $btnAmdG.Add_Click({
            . (Join-Path $script:Root 'Modules\Show-S5GpuGuide.ps1')
            Show-S5AmdGpuGuide
        })
    }
    $btnAmdT = Get-S5UiElement $window 'BtnGpuAmdTweaks'
    if ($btnAmdT) {
        $btnAmdT.Add_Click({
            . (Join-Path $script:Root 'Modules\GpuAmd-S5.ps1')
            try {
                Invoke-S5GpuAmdTweaks
                [System.Windows.MessageBox]::Show('AMD registry tweaks applied.', '5s Tweaks', 'OK', 'Information') | Out-Null
            } catch {
                [System.Windows.MessageBox]::Show("$_", '5s Tweaks', 'OK', 'Warning') | Out-Null
            }
        })
    }
    $btnNv = Get-S5UiElement $window 'BtnGpuNvidiaGuide'
    if ($btnNv) {
        $btnNv.Add_Click({
            $img = Join-Path $script:Root 'Assets\nvidia-3d-settings-guide.png'
            if (Test-Path $img) {
                Start-Process -FilePath $img
            } else {
                [System.Windows.MessageBox]::Show(
                    "NVIDIA: Control Panel → Manage 3D → Global`nLow Latency On · Max performance · V-Sync Off · Sharpening Off",
                    '5s Tweaks — NVIDIA', 'OK', 'Information') | Out-Null
            }
        })
    }

    $btnApply = Get-S5UiElement $window 'BtnApply'
    if ($btnApply) {
        $btnApply.Add_Click({
            $ids = @($script:SelectedIds.GetEnumerator() | Where-Object { $_.Value } | ForEach-Object { $_.Key })
            if ($ids.Count -eq 0) {
                [System.Windows.MessageBox]::Show('Select at least one tweak.', '5s Tweaks', 'OK', 'Warning') | Out-Null
                return
            }
            if (-not (Show-S5RebootConfirmDialog -Ids $ids)) { return }
            $warnIds = @('vbs-disable', 'memory-integrity-disable', 'advanced-edge-remove', 'advanced-onedrive-remove', 'services-aggressive-tier', 'gpu-disable-mpo', 'background-trim-moderate')
            $advanced = @($ids | Where-Object { $_ -in $warnIds })
            if ($advanced.Count -gt 0) {
                $r = [System.Windows.MessageBox]::Show("Advanced tweaks: $($advanced -join ', ').`nContinue?", '5s Tweaks', 'YesNo', 'Warning')
                if ($r -ne 'Yes') { return }
            }
            $doRp = $script:ChkRestorePoint -and $script:ChkRestorePoint.IsChecked
            Invoke-S5ApplySelected -Ids $ids -CreateRestorePoint ([bool]$doRp)
        })
    }

    $window.Add_Closing({
        param($sender, $e)
        if ($script:ChkRestartOnExit -and $script:ChkRestartOnExit.IsChecked -and $script:LastApplyNeedsReboot) {
            $r = [System.Windows.MessageBox]::Show(
                "Restart Windows in 5 seconds to finish tweaks?`nCancel with: shutdown /a`n`nTweaks: $($script:PendingRebootIds -join ', ')",
                '5s Tweaks — Restart', 'YesNo', 'Question')
            if ($r -eq 'Yes') { Start-S5DelayedRestart -Seconds 5 }
        }
        Save-S5UserState -State @{
            CreateRestorePoint = [bool]($script:ChkRestorePoint -and $script:ChkRestorePoint.IsChecked)
            RestartOnExit      = [bool]($script:ChkRestartOnExit -and $script:ChkRestartOnExit.IsChecked)
        }
    })

    $saved = Get-S5UserState
    if ($saved) {
        if ($null -ne $saved.CreateRestorePoint -and $script:ChkRestorePoint) { $script:ChkRestorePoint.IsChecked = [bool]$saved.CreateRestorePoint }
        if ($null -ne $saved.RestartOnExit -and $script:ChkRestartOnExit) {
            $script:ChkRestartOnExit.IsChecked = [bool]$saved.RestartOnExit
            Update-S5RestartCheckboxStyle
        }
    }

    Write-S5UiLog "[INFO] 5s Tweaks $(Get-S5VersionDisplay) | AES-256 backups (.s5enc) | by 5s"
    Invoke-S5SystemScan
    Refresh-S5TweakList
    [void]$window.ShowDialog()
}
