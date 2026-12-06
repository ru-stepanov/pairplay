#Requires -Version 7.2
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$AppDirectory,
    [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9][A-Za-z0-9._-]*\.exe$')][string]$AppExecutable,
    [Parameter(Mandatory)][ValidatePattern('^\d+\.\d+\.\d+(?:-[A-Za-z0-9]+(?:[.-][A-Za-z0-9]+)*)?$')][string]$Version,
    [Parameter(Mandatory)][string]$OutputDirectory,
    [Parameter(Mandatory)][string]$LicenseDirectory,
    [string]$ISCC
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$ProgressPreference = 'SilentlyContinue'

$root = Split-Path -Parent $PSScriptRoot
$driverLock = (Get-Content -LiteralPath (Join-Path $root 'upstream-lock.json') -Raw | ConvertFrom-Json).virtualDisplayDriver
$driverTag = $driverLock.version
$driverCommit = $driverLock.commit
$webViewName = 'MicrosoftEdgeWebView2RuntimeInstallerX64.exe'
$webViewUrl = 'https://go.microsoft.com/fwlink/p/?LinkId=2124701'
$webViewTermsUrl = 'https://developer.microsoft.com/microsoft-edge/api/eula/webview2?locale=en-us'

function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}

function Convert-WebViewTermsToText([string]$Html) {
    $text = $Html -replace '\s+', ' '
    $text = $text -replace '(?i)<a\b[^>]*href="([^"]+)"[^>]*>(.*?)</a>', '$2 ($1)'
    $text = $text -replace '(?i)</(?:p|h[1-6]|li)>|<br\s*/?>|<hr\s*/?>', "`r`n`r`n"
    $text = $text -replace '(?i)<li\b[^>]*>', '- ' -replace '<[^>]+>', ''
    return ([Net.WebUtility]::HtmlDecode($text) -replace '[^\S\r\n]+', ' ' -replace ' *\r\n *', "`r`n").Trim()
}

function Get-VerifiedDownload([string]$Uri, [string]$Destination, [string]$Sha256) {
    if (Test-Path -LiteralPath $Destination) {
        if ((Get-Sha256 $Destination) -ne $Sha256) {
            throw "SHA-256 mismatch for $Destination. Remove the cached file and retry."
        }
        return
    }

    $download = "$Destination.$([Guid]::NewGuid()).download"
    try {
        Invoke-WebRequest -Uri $Uri -OutFile $download
        if ((Get-Sha256 $download) -ne $Sha256) { throw "SHA-256 mismatch for $Uri." }
        Move-Item -LiteralPath $download -Destination $Destination -Force
    } finally {
        if (Test-Path -LiteralPath $download) { Remove-Item -LiteralPath $download -Force }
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
$appNotices = @('LICENSE', 'README.md', 'THIRD-PARTY-NOTICES.md', 'AUDIO-NOTICES.txt', 'NATIVE-SOURCE-NOTICES.txt')
foreach ($required in @(
    (Join-Path $app $AppExecutable),
    (Join-Path $app "$AppExecutable.build.json"),
    (Join-Path $app 'sender\MirrorMe.Sender.exe'),
    (Join-Path $app 'sender\sender.build.json'),
    (Join-Path $licenses 'file-inventory.json'),
    $driverInstallerCompiler
) + ($appNotices | ForEach-Object { Join-Path $app $_ })) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) { throw "Required installer input is missing: $required." }
}
$appReceipt = Get-Content -LiteralPath (Join-Path $app "$AppExecutable.build.json") -Raw | ConvertFrom-Json
$senderReceipt = Get-Content -LiteralPath (Join-Path $app 'sender\sender.build.json') -Raw | ConvertFrom-Json
if (-not $appReceipt.singleFileWorkerVerified -or $appReceipt.backend -ne 'native' -or
    $appReceipt.applicationSha256 -ne (Get-Sha256 (Join-Path $app $AppExecutable)) -or
    $senderReceipt.executableSha256 -ne (Get-Sha256 (Join-Path $app 'sender\MirrorMe.Sender.exe')) -or
    $appReceipt.senderExecutableSha256 -ne $senderReceipt.executableSha256) {
    throw 'The application and sender must match the verified native build receipts.'
}

$cache = (New-Item -ItemType Directory -Force -Path (Join-Path $root 'build/installer-prerequisites')).FullName
$driver = Join-Path $cache 'VirtualDisplayDriver-x64.zip'
$driverSource = Join-Path $cache "Virtual-Display-Driver-source-$driverTag.zip"
Get-VerifiedDownload "https://github.com/VirtualDrivers/Virtual-Display-Driver/releases/download/$driverTag/VirtualDisplayDriver-x64.Driver.Only.zip" $driver $driverLock.archiveSha256
Get-VerifiedDownload "https://codeload.github.com/VirtualDrivers/Virtual-Display-Driver/zip/$driverCommit" $driverSource $driverLock.sourceArchiveSha256

$stage = (New-Item -ItemType Directory -Path (Join-Path $cache ('stage-' + [Guid]::NewGuid()))).FullName
try {
    $stageApp = (New-Item -ItemType Directory -Path (Join-Path $stage 'app')).FullName
    $stagePrerequisites = (New-Item -ItemType Directory -Path (Join-Path $stage 'prerequisites')).FullName
    $stagedWebView = Join-Path $stagePrerequisites $webViewName
    $response = Invoke-WebRequest -Uri $webViewUrl -OutFile $stagedWebView -PassThru
    $resolvedUri = $response.BaseResponse.RequestMessage.RequestUri
    if ($resolvedUri.Scheme -ne 'https' -or [IO.Path]::GetFileName($resolvedUri.AbsolutePath) -ne $webViewName) {
        throw 'Microsoft did not return the x64 Standalone Installer.'
    }
    $webViewSource = $resolvedUri.GetLeftPart([UriPartial]::Path)
    $webViewFile = Get-Item -LiteralPath $stagedWebView
    if ($webViewFile.Length -lt 50MB -or -not $webViewFile.VersionInfo.ProductVersion) {
        throw 'The WebView2 prerequisite must be the full Evergreen Standalone Installer.'
    }
    Assert-Publisher $stagedWebView 'Microsoft Corporation'

    foreach ($file in @($AppExecutable, "$AppExecutable.build.json", 'sender') + $appNotices) {
        Copy-Item -LiteralPath (Join-Path $app $file) -Destination $stageApp -Recurse
    }
    Copy-Item -LiteralPath $licenses -Destination (Join-Path $stageApp 'licenses') -Recurse
    Copy-Item -LiteralPath (Join-Path $root 'LICENSE') -Destination (Join-Path $stageApp 'licenses\Pairplay-GPL-3.0.txt')
    Copy-Item -LiteralPath (Join-Path $root 'NOTICE') -Destination (Join-Path $stageApp 'PAIRPLAY-NOTICE.txt')
    @"
Pairplay $Version corresponding source and build/install recipes
https://github.com/ru-stepanov/pairplay/releases/tag/v$Version

Download both Pairplay-$Version-corresponding-source.zip and Pairplay-$Version-project-source.zip.
The separately licensed Virtual Display Driver source is on the same release page.
"@ | Set-Content -LiteralPath (Join-Path $stageApp 'SOURCE.txt')
    $distributionTerms = (Invoke-RestMethod -Uri $webViewTermsUrl).evergreenHtml
    $consumerTerms = (Invoke-RestMethod -Uri "$webViewTermsUrl&consumer=true").consumerHtml
    foreach ($terms in @($distributionTerms, $consumerTerms)) {
        if ($terms.Length -lt 10000 -or $terms -notmatch 'MICROSOFT EDGE WEBVIEW2 RUNTIME') {
            throw 'Microsoft did not return the complete Evergreen WebView2 license terms.'
        }
    }

    $webViewLicenseDir = Join-Path $stageApp 'licenses'
    $distributionTermsFile = Join-Path $webViewLicenseDir 'Microsoft-WebView2-Distribution-Terms.html'
    $consumerTermsFile = Join-Path $webViewLicenseDir 'Microsoft-WebView2-End-User-Terms.html'
    $noticeFile = Join-Path $webViewLicenseDir 'Microsoft-WebView2-Agreement.txt'
    '<!doctype html><meta charset="utf-8">' + $distributionTerms | Set-Content -LiteralPath $distributionTermsFile -Encoding utf8
    '<!doctype html><meta charset="utf-8">' + $consumerTerms | Set-Content -LiteralPath $consumerTermsFile -Encoding utf8
    $notice = @'
The agreement below applies to the Microsoft Edge WebView2 Evergreen Runtime included with Pairplay. The runtime is shared with other applications. Setup installs it from this package if the machine runtime is missing. Microsoft may update the runtime independently.

Pairplay includes Microsoft Defender SmartScreen through WebView2. SmartScreen collects and sends end-user information to Microsoft as described in the Microsoft Privacy Statement and the Microsoft Edge Privacy Whitepaper.
https://aka.ms/privacy
https://learn.microsoft.com/en-us/microsoft-edge/privacy-whitepaper#smartscreen

Pairplay's own license and source information are provided separately with the application.
'@
    $termsText = Convert-WebViewTermsToText $consumerTerms
    "$notice`r`n`r`n$termsText" | Set-Content -LiteralPath $noticeFile -Encoding utf8

    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = [IO.Compression.ZipFile]::OpenRead($driver)
    try {
        foreach ($file in @('MttVDD.inf', 'MttVDD.cat', 'MttVDD.dll')) {
            $entry = $zip.GetEntry($file)
            if (-not $entry) { throw "Signed driver archive is missing $file." }
            [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, (Join-Path $stagePrerequisites $file))
        }
    } finally { $zip.Dispose() }
    Assert-Publisher (Join-Path $stagePrerequisites 'MttVDD.cat') 'SignPath Foundation'

    $zip = [IO.Compression.ZipFile]::OpenRead($driverSource)
    try {
        $entry = $zip.GetEntry("Virtual-Display-Driver-$driverCommit/LICENSE")
        if (-not $entry) { throw 'Driver source archive is missing its license.' }
        [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, (Join-Path $stageApp 'licenses\Virtual-Display-Driver-LICENSE.txt'))
    } finally { $zip.Dispose() }

    $driverHelper = Join-Path $stagePrerequisites 'Install-VirtualDisplay.exe'
    & $driverInstallerCompiler /nologo /target:exe /platform:x64 /optimize+ "/out:$driverHelper" (Join-Path $PSScriptRoot 'Install-VirtualDisplay.cs')
    if ($LASTEXITCODE -ne 0) { throw "Virtual display installer compilation failed ($LASTEXITCODE)." }
    & $driverHelper --check
    if ($LASTEXITCODE -ne 0) { throw "Read-only virtual display installer self-check failed ($LASTEXITCODE)." }

    $buildRecord = Join-Path $stageApp 'installer-inputs.json'
    [ordered]@{
        version = $Version
        webView2 = [ordered]@{
            kind = 'Evergreen Standalone x64'
            source = $webViewSource
            installerVersion = $webViewFile.VersionInfo.ProductVersion
            size = $webViewFile.Length
            sha256 = Get-Sha256 $stagedWebView
            endUserTermsSha256 = Get-Sha256 $consumerTermsFile
            distributionTermsSha256 = Get-Sha256 $distributionTermsFile
        }
        virtualDisplayDriver = [ordered]@{
            version = $driverTag
            sourceCommit = $driverCommit
            archiveSha256 = $driverLock.archiveSha256
            sourceArchiveSha256 = $driverLock.sourceArchiveSha256
        }
    } | ConvertTo-Json | Set-Content -LiteralPath $buildRecord

    $versionNumbers = ($Version -split '-', 2)[0]
    & $ISCC "/DStage=$stage" "/DAppExecutable=$AppExecutable" "/DAppVersion=$Version" "/DVersionNumbers=$versionNumbers" "/DInstallerOutput=$output" (Join-Path $PSScriptRoot 'Pairplay.iss')
    if ($LASTEXITCODE -ne 0) { throw "Inno Setup compilation failed ($LASTEXITCODE)." }

    $artifact = Join-Path $output "Pairplay-Setup-x64-$Version.exe"
    if (-not (Test-Path -LiteralPath $artifact -PathType Leaf)) { throw "Missing Inno Setup output: $artifact." }
    Copy-Item -LiteralPath $driverSource -Destination $output -Force
    Copy-Item -LiteralPath $buildRecord -Destination $output -Force
    Write-Output $artifact
} finally {
    Remove-Item -LiteralPath $stage -Recurse -Force
}
