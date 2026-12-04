[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$AppDirectory,
    [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9][A-Za-z0-9._-]*\.exe$')][string]$AppExecutable,
    [Parameter(Mandatory)][ValidatePattern('^\d+(\.\d+){1,3}$')][string]$Version,
    [Parameter(Mandatory)][string]$OutputDirectory,
    [Parameter(Mandatory)][string]$LicenseDirectory,
    [string]$ISCC,
    [string]$WebView2Installer
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$ProgressPreference = 'SilentlyContinue'

$driverTag = '26.12.2'
$driverCommit = 'd2ad2d565a740b47db2f890fdd31b3e65e6952e7'
$driverArchiveHash = 'cbd79708437d8b431343f602e48cc80806f6d0238930adaa5e0f5ca26c2f18ce'
$driverSourceHash = 'f42fa95283694c62c74400fa0e9e46d8fc6327a22178e3b9a4e9c69e8ce2491e'

function Get-VerifiedDownload([string]$Uri, [string]$Destination, [string]$Sha256) {
    if (-not (Test-Path -LiteralPath $Destination)) {
        Invoke-WebRequest -UseBasicParsing -Uri $Uri -OutFile "$Destination.download"
        Move-Item -LiteralPath "$Destination.download" -Destination $Destination
    }
    if ($Sha256 -and (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash -ne $Sha256) {
        throw "SHA-256 mismatch for $Destination. Remove the cached file and retry."
    }
}

function Assert-Publisher([string]$Path, [string]$Publisher) {
    $signature = Get-AuthenticodeSignature -LiteralPath $Path
    if ($signature.Status -ne 'Valid' -or
        $signature.SignerCertificate.GetNameInfo([Security.Cryptography.X509Certificates.X509NameType]::SimpleName, $false) -ne $Publisher) {
        throw "Invalid or unexpected Authenticode publisher for $Path. Expected $Publisher."
    }
}

if (-not $ISCC) {
    $compiler = Get-Command ISCC.exe -ErrorAction SilentlyContinue
    if ($compiler) { $ISCC = $compiler.Source }
    else {
        $programFilesX86 = [Environment]::GetFolderPath('ProgramFilesX86')
        $ISCC = @('Inno Setup 7', 'Inno Setup 6') | ForEach-Object {
            Join-Path $programFilesX86 "$_\ISCC.exe"
        } | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
    }
}
if (-not $ISCC -or -not (Test-Path -LiteralPath $ISCC -PathType Leaf)) {
    throw 'Install Inno Setup 6.3 or later and supply its ISCC.exe path.'
}
$ISCC = (Resolve-Path -LiteralPath $ISCC).Path
$app = (Resolve-Path -LiteralPath $AppDirectory).Path
$licenses = (Resolve-Path -LiteralPath $LicenseDirectory).Path
$output = (New-Item -ItemType Directory -Force -Path $OutputDirectory).FullName
$driverInstallerCompiler = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
foreach ($required in @(
    (Join-Path $app $AppExecutable),
    (Join-Path $app 'sender\MirrorMe.Sender.exe'),
    (Join-Path $app 'sender\sender.build.json'),
    $driverInstallerCompiler
)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) { throw "Required installer input is missing: $required." }
}
if (-not (Get-ChildItem -LiteralPath $licenses -Recurse -File | Select-Object -First 1)) {
    throw "License directory is empty: $licenses."
}

$cache = (New-Item -ItemType Directory -Force -Path (Join-Path $PSScriptRoot '.prerequisites')).FullName
$driver = Join-Path $cache 'VirtualDisplayDriver-x64.zip'
$driverSource = Join-Path $cache "Virtual-Display-Driver-source-$driverTag.zip"
Get-VerifiedDownload "https://github.com/VirtualDrivers/Virtual-Display-Driver/releases/download/$driverTag/VirtualDisplayDriver-x64.Driver.Only.zip" $driver $driverArchiveHash
Get-VerifiedDownload "https://codeload.github.com/VirtualDrivers/Virtual-Display-Driver/zip/$driverCommit" $driverSource $driverSourceHash
if (-not $WebView2Installer) {
    $WebView2Installer = Join-Path $cache 'WebView2.exe'
    Get-VerifiedDownload 'https://go.microsoft.com/fwlink/p/?LinkId=2124701' $WebView2Installer ''
}
Assert-Publisher $WebView2Installer 'Microsoft Corporation'

$stage = (New-Item -ItemType Directory -Path (Join-Path $PSScriptRoot ('.stage-' + [Guid]::NewGuid()))).FullName
$stageApp = (New-Item -ItemType Directory -Path (Join-Path $stage 'app')).FullName
$stagePrerequisites = (New-Item -ItemType Directory -Path (Join-Path $stage 'prerequisites')).FullName
try {
    Copy-Item -LiteralPath (Join-Path $app $AppExecutable), (Join-Path $app 'sender') -Destination $stageApp -Recurse
    Copy-Item -LiteralPath $licenses -Destination (Join-Path $stageApp 'licenses') -Recurse
    foreach ($notice in @('LICENSE', 'README.md', 'THIRD-PARTY-NOTICES.md', 'AUDIO-NOTICES.txt', 'NATIVE-SOURCE-NOTICES.txt')) {
        $path = Join-Path $app $notice
        if (Test-Path -LiteralPath $path -PathType Leaf) { Copy-Item -LiteralPath $path -Destination $stageApp }
    }

    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = [IO.Compression.ZipFile]::OpenRead($driver)
    try {
        foreach ($file in @('MttVDD.inf', 'MttVDD.cat', 'MttVDD.dll')) {
            [IO.Compression.ZipFileExtensions]::ExtractToFile($zip.GetEntry($file), (Join-Path $stagePrerequisites $file))
        }
    } finally { $zip.Dispose() }
    Assert-Publisher (Join-Path $stagePrerequisites 'MttVDD.cat') 'SignPath Foundation'

    $zip = [IO.Compression.ZipFile]::OpenRead($driverSource)
    try {
        $entry = $zip.GetEntry("Virtual-Display-Driver-$driverCommit/LICENSE")
        [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, (Join-Path $stageApp 'licenses\Virtual-Display-Driver-LICENSE.txt'))
    } finally { $zip.Dispose() }
    Copy-Item -LiteralPath $WebView2Installer -Destination (Join-Path $stagePrerequisites 'WebView2.exe')

    $driverHelper = Join-Path $stagePrerequisites 'Install-VirtualDisplay.exe'
    & $driverInstallerCompiler /nologo /target:exe /platform:x64 /optimize+ "/out:$driverHelper" (Join-Path $PSScriptRoot 'Install-VirtualDisplay.cs')
    if ($LASTEXITCODE -ne 0) { throw "Virtual display installer compilation failed ($LASTEXITCODE)." }
    & $driverHelper --check
    if ($LASTEXITCODE -ne 0) { throw "Read-only virtual display installer self-check failed ($LASTEXITCODE)." }

    & $ISCC "/DStage=$stage" "/DAppExecutable=$AppExecutable" "/DAppVersion=$Version" "/DInstallerOutput=$output" (Join-Path $PSScriptRoot 'Pairplay.iss')
    if ($LASTEXITCODE -ne 0) { throw "Inno Setup compilation failed ($LASTEXITCODE)." }

    $artifact = Join-Path $output "Pairplay-Setup-x64-$Version.exe"
    if (-not (Test-Path -LiteralPath $artifact -PathType Leaf)) { throw "Missing Inno Setup output: $artifact." }
    Copy-Item -LiteralPath $driverSource -Destination $output -Force
    Write-Output $artifact
} finally {
    $installerRoot = (Resolve-Path -LiteralPath $PSScriptRoot).Path.TrimEnd('\') + '\'
    $stage = (Resolve-Path -LiteralPath $stage).Path
    if ($stage.StartsWith($installerRoot, [StringComparison]::OrdinalIgnoreCase)) {
        Remove-Item -LiteralPath $stage -Recurse -Force
    }
}
