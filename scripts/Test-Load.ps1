$global:S5Root = 'c:\Users\fives\OneDrive\Desktop\opti'
$global:S5DataRoot = Join-Path $global:S5Root 'Data'
. (Join-Path $global:S5Root 'Modules\S5-Common.ps1')
. (Join-Path $global:S5Root 'Modules\TweakCatalog.ps1')
. (Join-Path $global:S5Root 'Modules\SystemDetect.ps1')
$count = (Get-S5TweakCatalog).Count
$roblox = @(Get-S5GamePresetIds -GameName 'Roblox').Count
Write-Output "Catalog: $count tweaks"
Write-Output "Roblox preset: $roblox ids"
Write-Output "Version: $(Get-S5VersionDisplay)"
