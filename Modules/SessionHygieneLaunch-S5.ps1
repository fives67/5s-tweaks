$script:Root = $global:S5Root

function Invoke-S5SessionHygieneLaunch {
    $touched = 0
    try { Clear-RecycleBin -Force -ErrorAction SilentlyContinue; $touched++ } catch { }

    foreach ($p in @($env:TEMP, "$env:LOCALAPPDATA\Temp", "$env:WINDIR\Temp")) {
        if (-not (Test-Path $p)) { continue }
        Get-ChildItem $p -Force -ErrorAction SilentlyContinue | ForEach-Object {
            try {
                if ($_.PSIsContainer) { Remove-Item $_.FullName -Recurse -Force -ErrorAction SilentlyContinue }
                else { Remove-Item $_.FullName -Force -ErrorAction SilentlyContinue }
                $touched++
            } catch { }
        }
    }
    return $touched
}
