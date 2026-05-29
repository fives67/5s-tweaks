$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$appRoot = Join-Path $root '5sTweaksApp'
$out = Join-Path $appRoot '5sTweaks.g.resources'

$bamlFiles = Get-ChildItem -Path $appRoot -Filter '*.baml' -Recurse -File |
    Where-Object { $_.FullName -notmatch '\\(bin|obj)\\' }

$writer = [System.Resources.ResourceWriter]::new($out)
try {
    foreach ($file in $bamlFiles) {
        $rel = $file.FullName.Substring($appRoot.Length).TrimStart('\', '/').Replace('\', '/')
        $bytes = [IO.File]::ReadAllBytes($file.FullName)
        $stream = [IO.MemoryStream]::new($bytes)
        $writer.AddResource($rel, $stream)
        Write-Host "  + $rel ($([math]::Round($bytes.Length/1KB, 1)) KB)"
    }
    $writer.Generate()
}
finally {
    $writer.Close()
}

Write-Host "Wrote $out ($([math]::Round((Get-Item $out).Length/1MB, 2)) MB)" -ForegroundColor Green
