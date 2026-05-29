$script:Root = $global:S5Root
$script:DataRoot = $global:S5DataRoot
$script:S5CryptoMagic = [byte[]](0x53, 0x35, 0x45, 0x4E) 
$script:S5CryptoVersion = 1
$script:S5Pbkdf2Iterations = 100000

function Get-S5ConfigDir {
    $dir = Join-Path $script:Root 'Config'
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    return $dir
}

function Get-S5MachineGuid {
    try {
        (Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Cryptography' -Name 'MachineGuid' -ErrorAction Stop).MachineGuid
    } catch {
        $env:COMPUTERNAME
    }
}

function Get-S5MasterSecret {
    $keyFile = Join-Path (Get-S5ConfigDir) '.s5master'
    $entropy = [System.Text.Encoding]::UTF8.GetBytes("5sTweaks|v1|$((Get-S5MachineGuid))")

    if (Test-Path $keyFile) {
        $protected = [IO.File]::ReadAllBytes($keyFile)
        return [System.Security.Cryptography.ProtectedData]::Unprotect(
            $protected, $entropy, [System.Security.Cryptography.DataProtectionScope]::CurrentUser
        )
    }

    $secret = New-Object byte[] 32
    [System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($secret)
    $protectedNew = [System.Security.Cryptography.ProtectedData]::Protect(
        $secret, $entropy, [System.Security.Cryptography.DataProtectionScope]::CurrentUser
    )
    [IO.File]::WriteAllBytes($keyFile, $protectedNew)
    return $secret
}

function Get-S5DerivedKey {
    param([byte[]]$Salt)
    $master = Get-S5MasterSecret
    $guidBytes = [System.Text.Encoding]::UTF8.GetBytes((Get-S5MachineGuid))
    $password = New-Object byte[] ($master.Length + $guidBytes.Length)
    [Array]::Copy($master, 0, $password, 0, $master.Length)
    [Array]::Copy($guidBytes, 0, $password, $master.Length, $guidBytes.Length)

    $derive = New-Object System.Security.Cryptography.Rfc2898DeriveBytes($password, $Salt, $script:S5Pbkdf2Iterations)
    try { return $derive.GetBytes(32) }
    finally { $derive.Dispose() }
}

function Protect-S5Data {
    param([byte[]]$PlainBytes)
    if ($null -eq $PlainBytes) { $PlainBytes = [byte[]]@() }

    $salt = New-Object byte[] 16
    $iv = New-Object byte[] 16
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    $rng.GetBytes($salt)
    $rng.GetBytes($iv)
    $rng.Dispose()

    $key = Get-S5DerivedKey -Salt $salt
    $aes = [System.Security.Cryptography.Aes]::Create()
    $aes.Mode = [System.Security.Cryptography.CipherMode]::CBC
    $aes.Padding = [System.Security.Cryptography.PaddingMode]::PKCS7
    $aes.KeySize = 256
    $aes.Key = $key
    $aes.IV = $iv

    $encryptor = $aes.CreateEncryptor()
    try {
        $cipher = $encryptor.TransformFinalBlock($PlainBytes, 0, $PlainBytes.Length)
    } finally {
        $encryptor.Dispose()
        $aes.Dispose()
    }

    $payload = New-Object System.Collections.Generic.List[byte]
    $payload.AddRange($script:S5CryptoMagic)
    $payload.Add($script:S5CryptoVersion)
    $payload.AddRange($salt)
    $payload.AddRange($iv)
    $payload.AddRange($cipher)
    return $payload.ToArray()
}

function Unprotect-S5Data {
    param([byte[]]$EncryptedBytes)
    if ($EncryptedBytes.Length -lt 38) { throw 'Invalid S5 encrypted payload (too short).' }

    for ($i = 0; $i -lt 4; $i++) {
        if ($EncryptedBytes[$i] -ne $script:S5CryptoMagic[$i]) { throw 'Invalid S5 encrypted file (bad magic).' }
    }
    if ($EncryptedBytes[4] -ne $script:S5CryptoVersion) { throw 'Unsupported S5 encryption version.' }

    $salt = $EncryptedBytes[5..20]
    $iv = $EncryptedBytes[21..36]
    $cipher = $EncryptedBytes[37..($EncryptedBytes.Length - 1)]

    $key = Get-S5DerivedKey -Salt $salt
    $aes = [System.Security.Cryptography.Aes]::Create()
    $aes.Mode = [System.Security.Cryptography.CipherMode]::CBC
    $aes.Padding = [System.Security.Cryptography.PaddingMode]::PKCS7
    $aes.KeySize = 256
    $aes.Key = $key
    $aes.IV = $iv

    $decryptor = $aes.CreateDecryptor()
    try {
        return $decryptor.TransformFinalBlock($cipher, 0, $cipher.Length)
    } finally {
        $decryptor.Dispose()
        $aes.Dispose()
    }
}

function Save-S5EncryptedJson {
    param(
        [Parameter(Mandatory)]
        $Object,
        [Parameter(Mandatory)]
        [string]$Path
    )
    if (-not $Path.EndsWith('.s5enc', [StringComparison]::OrdinalIgnoreCase)) {
        $Path = [System.IO.Path]::ChangeExtension($Path, '.s5enc')
    }
    $dir = Split-Path $Path -Parent
    if ($dir -and -not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }

    $json = $Object | ConvertTo-Json -Depth 20 -Compress
    $plain = [System.Text.Encoding]::UTF8.GetBytes($json)
    $encrypted = Protect-S5Data -PlainBytes $plain
    [IO.File]::WriteAllBytes($Path, $encrypted)
}

function Read-S5EncryptedJson {
    param([Parameter(Mandatory)][string]$Path)
    if (-not (Test-Path $Path)) { return $null }
    $encrypted = [IO.File]::ReadAllBytes($Path)
    $plain = Unprotect-S5Data -EncryptedBytes $encrypted
    $json = [System.Text.Encoding]::UTF8.GetString($plain)
    return $json | ConvertFrom-Json
}

function Get-S5EncryptedPath {
    param([string]$BasePath)
    if ($BasePath.EndsWith('.s5enc', [StringComparison]::OrdinalIgnoreCase)) { return $BasePath }
    return [System.IO.Path]::ChangeExtension($BasePath, '.s5enc')
}

function Save-S5UserState {
    param($State)
    $path = Join-Path (Get-S5ConfigDir) 'user-state.s5enc'
    Save-S5EncryptedJson -Object $State -Path $path
}

function Get-S5UserState {
    $path = Join-Path (Get-S5ConfigDir) 'user-state.s5enc'
    return Read-S5EncryptedJson -Path $path
}
