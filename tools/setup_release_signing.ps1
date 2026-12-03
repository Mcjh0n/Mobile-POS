$ErrorActionPreference = 'Stop'

$projectRoot = Split-Path -Parent $PSScriptRoot
$androidDirectory = Join-Path $projectRoot 'android'
$propertiesPath = Join-Path $androidDirectory 'key.properties'
$keystorePath = Join-Path (Join-Path $env:USERPROFILE 'keys') 'jrt-motorparts.jks'

if (Test-Path -LiteralPath $propertiesPath) {
    throw "Signing properties already exist at $propertiesPath. Keep them and the matching keystore; this setup script will not overwrite them."
}
if (Test-Path -LiteralPath $keystorePath) {
    throw "A keystore already exists at $keystorePath. Do not replace it; configure key.properties from its existing alias and passwords."
}

$keytool = (Get-Command keytool.exe -ErrorAction SilentlyContinue).Source
if (-not $keytool) {
    $androidStudioKeytool = 'C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe'
    if (Test-Path -LiteralPath $androidStudioKeytool) {
        $keytool = $androidStudioKeytool
    }
}
if (-not $keytool) {
    throw 'keytool.exe was not found. Install or configure a JDK, then run this script again.'
}

$alias = (Read-Host 'Enter a signing key alias (letters, numbers, dot, underscore, hyphen)').Trim()
if ($alias -notmatch '^[A-Za-z0-9._-]+$') {
    throw 'The alias must use only letters, numbers, dot, underscore, or hyphen.'
}

$storeSecure = Read-Host 'Enter a keystore password (at least 6 characters)' -AsSecureString
$keySecure = Read-Host 'Enter a private-key password (at least 6 characters)' -AsSecureString
if ($storeSecure.Length -lt 6 -or $keySecure.Length -lt 6) {
    throw 'Both passwords must have at least 6 characters.'
}

function ConvertTo-PlainText([System.Security.SecureString] $value) {
    $pointer = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($value)
    try {
        return [Runtime.InteropServices.Marshal]::PtrToStringBSTR($pointer)
    }
    finally {
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($pointer)
    }
}

function Escape-PropertiesValue([string] $value) {
    return $value.Replace('\', '\\').Replace(' ', '\ ').Replace(':', '\:').Replace('=', '\=').Replace('#', '\#').Replace('!', '\!').Replace("`r", '\r').Replace("`n", '\n')
}

$storePassword = ConvertTo-PlainText $storeSecure
$keyPassword = ConvertTo-PlainText $keySecure
$storeEnvironmentName = 'JRT_MOTORPARTS_STORE_PASSWORD'
$keyEnvironmentName = 'JRT_MOTORPARTS_KEY_PASSWORD'
$exitCode = 1

try {
    New-Item -ItemType Directory -Path (Split-Path -Parent $keystorePath) -Force | Out-Null
    [Environment]::SetEnvironmentVariable($storeEnvironmentName, $storePassword, 'Process')
    [Environment]::SetEnvironmentVariable($keyEnvironmentName, $keyPassword, 'Process')

    $arguments = @(
        '-genkeypair',
        '-v',
        '-keystore', $keystorePath,
        '-storetype', 'JKS',
        '-alias', $alias,
        '-keyalg', 'RSA',
        '-keysize', '2048',
        '-validity', '10000',
        '-dname', 'CN=JRT Sales, OU=Motor Parts POS, O=JRT, L=Manila, ST=Metro Manila, C=PH',
        '-storepass:env', $storeEnvironmentName,
        '-keypass:env', $keyEnvironmentName
    )
    & $keytool @arguments
    if ($LASTEXITCODE -ne 0) {
        throw "keytool failed with exit code $LASTEXITCODE. No signing properties were written."
    }

    & $keytool -list -keystore $keystorePath -storetype JKS -storepass:env $storeEnvironmentName
    if ($LASTEXITCODE -ne 0) {
        throw 'The new keystore could not be validated. No signing properties were written.'
    }

    $properties = @(
        "storePassword=$(Escape-PropertiesValue $storePassword)"
        "keyPassword=$(Escape-PropertiesValue $keyPassword)"
        "keyAlias=$(Escape-PropertiesValue $alias)"
    "storeFile=$($keystorePath.Replace('\', '/'))"
    ) -join "`n"
    [IO.File]::WriteAllText(
        $propertiesPath,
        "$properties`n",
        [Text.UTF8Encoding]::new($false)
    )

    $exitCode = 0
    Write-Host "Release signing is configured. Passwords were not printed."
    Write-Host "Keystore: $keystorePath"
    Write-Host "Local signing properties: $propertiesPath (Git ignored)"
}
finally {
    [Environment]::SetEnvironmentVariable($storeEnvironmentName, $null, 'Process')
    [Environment]::SetEnvironmentVariable($keyEnvironmentName, $null, 'Process')
    $storePassword = $null
    $keyPassword = $null
    $storeSecure.Dispose()
    $keySecure.Dispose()
}

if ($exitCode -ne 0) {
    exit $exitCode
}
