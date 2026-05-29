$ErrorActionPreference = 'Stop'
$outDir = Join-Path $PSScriptRoot '..\5sTweaksApp\5sTweaks\Assets'
New-Item -ItemType Directory -Path $outDir -Force | Out-Null

Add-Type -AssemblyName System.Drawing
$sizes = @(16, 32, 48, 64, 128, 256)
$images = New-Object System.Collections.Generic.List[System.Drawing.Bitmap]

foreach ($size in $sizes) {
    $bmp = New-Object System.Drawing.Bitmap $size, $size
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.Clear([System.Drawing.Color]::FromArgb(6, 10, 16))

    $pad = [math]::Max(1, [int]($size * 0.05))
    $rect = New-Object System.Drawing.Rectangle $pad, $pad, ($size - 2 * $pad), ($size - 2 * $pad)

    $gb = New-Object System.Drawing.Drawing2D.LinearGradientBrush($rect, `
        [System.Drawing.Color]::FromArgb(0, 245, 160), `
        [System.Drawing.Color]::FromArgb(91, 157, 255), `
        135)
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $r = [single]($size * 0.22)
    $path.AddArc($rect.X, $rect.Y, $r * 2, $r * 2, 180, 90)
    $path.AddArc($rect.Right - $r * 2, $rect.Y, $r * 2, $r * 2, 270, 90)
    $path.AddArc($rect.Right - $r * 2, $rect.Bottom - $r * 2, $r * 2, $r * 2, 0, 90)
    $path.AddArc($rect.X, $rect.Bottom - $r * 2, $r * 2, $r * 2, 90, 90)
    $path.CloseFigure()
    $g.FillPath($gb, $path)

    $fontSize = [math]::Max(7, [int]($size * 0.32))
    $font = New-Object System.Drawing.Font('Segoe UI', [single]$fontSize, [System.Drawing.FontStyle]::Bold)
    $sf = New-Object System.Drawing.StringFormat
    $sf.Alignment = [System.Drawing.StringAlignment]::Center
    $sf.LineAlignment = [System.Drawing.StringAlignment]::Center
    $g.DrawString('5s', $font, [System.Drawing.Brushes]::White, (New-Object System.Drawing.RectangleF 0, 0, $size, $size), $sf)

    $g.Dispose()
    [void]$images.Add($bmp)
}

$icoPath = Join-Path $outDir 'app.ico'
$fs = [System.IO.File]::Create($icoPath)
try {
    $icon = [System.Drawing.Icon]::FromHandle($images[$images.Count - 1].GetHicon())
    $icon.Save($fs)
} finally { $fs.Close() }

$logoPath = Join-Path $outDir 'logo.png'
$images[$images.Count - 1].Save($logoPath, [System.Drawing.Imaging.ImageFormat]::Png)

foreach ($bmp in $images) { $bmp.Dispose() }
Write-Host "Icon: $icoPath" -ForegroundColor Green
Write-Host "Logo: $logoPath" -ForegroundColor Green
