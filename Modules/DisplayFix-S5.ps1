function Invoke-S5RestoreDisplayBrightness {
    . (Join-Path $global:S5Root 'Modules\DisplayPersist-S5.ps1')
    Invoke-S5DisplayBrightnessFixPack
}
