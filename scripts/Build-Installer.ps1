#Requires -Version 7.2
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$AppDirectory,
    [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9][A-Za-z0-9._-]*\.exe$')][string]$AppExecutable,
    [Parameter(Mandatory)][ValidatePattern('^\d+\.\d+\.\d+(?:-[A-Za-z0-9]+(?:[.-][A-Za-z0-9]+)*)?$')][string]$Version,
    [Parameter(Mandatory)][string]$OutputDirectory,
    [Parameter(Mandatory)][string]$LicenseDirectory,
    [string]$ISCC,
    [string]$ProjectRoot = (Split-Path -Parent $PSScriptRoot)
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$ProgressPreference = 'SilentlyContinue'

$root = (Resolve-Path -LiteralPath $ProjectRoot).Path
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
$appNotices = @('LICENSE', 'README.md', 'THIRD-PARTY-NOTICES.md', 'AUDIO-NOTICES.txt', 'NATIVE-SOURCE-NOTICES.txt')
$projectDocuments = @('README.md', 'README.ru.md', 'CHANGELOG.md', 'CHANGELOG.ru.md', 'NOTICE', 'NOTICE.ru.md', 'LICENSE')
foreach ($required in @(
    (Join-Path $app $AppExecutable),
    (Join-Path $app "$AppExecutable.build.json"),
    (Join-Path $app 'sender\MirrorMe.Sender.exe'),
    (Join-Path $app 'sender\sender.build.json'),
    (Join-Path $licenses 'file-inventory.json')
) + ($appNotices | ForEach-Object { Join-Path $app $_ }) + ($projectDocuments | ForEach-Object { Join-Path $root $_ })) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) { throw "Required installer input is missing: $required." }
}
$documentation = Join-Path $root 'docs'
if (-not (Test-Path -LiteralPath $documentation -PathType Container)) {
    throw "Required project documentation is missing: $documentation."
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
    $projectDocs = (New-Item -ItemType Directory -Force -Path (Join-Path $stageApp 'docs\Pairplay')).FullName
    foreach ($document in $projectDocuments) {
        Copy-Item -LiteralPath (Join-Path $root $document) -Destination $projectDocs
    }
    Copy-Item -LiteralPath $documentation -Destination $projectDocs -Recurse
    @"
Pairplay $Version corresponding source and build/install recipes
https://github.com/ru-stepanov/pairplay/releases/tag/v$Version

Download both Pairplay-$Version-corresponding-source.zip and Pairplay-$Version-project-source.zip.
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
The agreement below applies to the Microsoft Edge WebView2 Evergreen Runtime included with Pairplay. If Windows has no runtime available, Setup installs this copy for the current user. Microsoft may update the runtime independently.

Ниже приведено лицензионное соглашение Microsoft Edge WebView2 Evergreen Runtime. Если среда выполнения отсутствует, установщик добавит ее для текущего пользователя. Microsoft может обновлять среду выполнения отдельно.

Pairplay includes Microsoft Defender SmartScreen through WebView2. SmartScreen collects and sends end-user information to Microsoft as described in the Microsoft Privacy Statement and the Microsoft Edge Privacy Whitepaper.
https://aka.ms/privacy
https://learn.microsoft.com/en-us/microsoft-edge/privacy-whitepaper#smartscreen

Pairplay's own license and source information are provided separately with the application.
'@
    $termsText = Convert-WebViewTermsToText $consumerTerms
    "$notice`r`n`r`n$termsText" | Set-Content -LiteralPath $noticeFile -Encoding utf8

    $buildRecord = Join-Path $stageApp 'installer-inputs.json'
    [ordered]@{
        version = $Version
        installScope = 'currentUser'
        webView2 = [ordered]@{
            kind = 'Evergreen Standalone x64'
            source = $webViewSource
            installerVersion = $webViewFile.VersionInfo.ProductVersion
            size = $webViewFile.Length
            sha256 = Get-Sha256 $stagedWebView
            endUserTermsSha256 = Get-Sha256 $consumerTermsFile
            distributionTermsSha256 = Get-Sha256 $distributionTermsFile
        }
    } | ConvertTo-Json | Set-Content -LiteralPath $buildRecord

    $versionNumbers = ($Version -split '-', 2)[0]
    & $ISCC "/DStage=$stage" "/DAppExecutable=$AppExecutable" "/DAppVersion=$Version" "/DVersionNumbers=$versionNumbers" "/DInstallerOutput=$output" (Join-Path $PSScriptRoot 'Pairplay.iss')
    if ($LASTEXITCODE -ne 0) { throw "Inno Setup compilation failed ($LASTEXITCODE)." }

    $artifact = Join-Path $output "Pairplay-Setup-x64-$Version.exe"
    if (-not (Test-Path -LiteralPath $artifact -PathType Leaf)) { throw "Missing Inno Setup output: $artifact." }
    Copy-Item -LiteralPath $buildRecord -Destination $output -Force
    Write-Output $artifact
} finally {
    $resolvedCache = (Resolve-Path -LiteralPath $cache).Path.TrimEnd('\') + '\'
    $resolvedStage = (Resolve-Path -LiteralPath $stage).Path
    if ($resolvedStage.StartsWith($resolvedCache, [StringComparison]::OrdinalIgnoreCase)) {
        Remove-Item -LiteralPath $resolvedStage -Recurse -Force
    }
}
