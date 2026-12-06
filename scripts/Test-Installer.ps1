#Requires -Version 7.2
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Installer,
    [Parameter(Mandatory)][string]$AppDirectory,
    [Parameter(Mandatory)][string]$AppExecutable,
    [Parameter(Mandatory)][string]$LicenseDirectory,
    [Parameter(Mandatory)][string]$LifecycleScript,
    [Parameter(Mandatory)][string]$LogDirectory,
    [Parameter(Mandatory)][string]$Version
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

function Assert-SameFile([string]$Original, [string]$Installed) {
    if (-not (Test-Path -LiteralPath $Installed -PathType Leaf) -or
        (Get-FileHash -LiteralPath $Original).Hash -ne (Get-FileHash -LiteralPath $Installed).Hash) {
        throw "Missing or changed installed file: $Installed"
    }
}

function Assert-SameTree([string]$Original, [string]$Installed) {
    $files = @(Get-ChildItem -LiteralPath $Original -Recurse -Force -File)
    if (-not $files.Count) { throw "Expected files under $Original." }
    foreach ($file in $files) {
        $relativePath = [IO.Path]::GetRelativePath($Original, $file.FullName)
        Assert-SameFile $file.FullName (Join-Path $Installed $relativePath)
    }
}

$installerFile = Get-Item -LiteralPath $Installer
$app = (Resolve-Path -LiteralPath $AppDirectory).Path
$licenses = (Resolve-Path -LiteralPath $LicenseDirectory).Path
$lifecycle = (Resolve-Path -LiteralPath $LifecycleScript).Path
$logs = (New-Item -ItemType Directory -Path $LogDirectory -Force).FullName
$testRoot = (New-Item -ItemType Directory -Path (Join-Path $env:RUNNER_TEMP ('Pairplay setup smoke ' + [Guid]::NewGuid()))).FullName
$installDir = Join-Path $testRoot 'Installed application'
$uninstaller = Join-Path $installDir 'unins000.exe'
$shortcut = Join-Path ([Environment]::GetFolderPath('CommonPrograms')) 'Pairplay.lnk'
$uninstallKey = 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\{ACD90E6F-8D7F-4F47-AA3C-9820A1D987A5}_is1'
$setupLog = Join-Path $logs 'setup.log'
$uninstallLog = Join-Path $logs 'uninstall.log'
$silentFlags = @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART')
$pathBefore = $env:PATH

try {
    if ((Test-Path -LiteralPath $uninstallKey) -or (Test-Path -LiteralPath $shortcut)) {
        throw 'Run the installer smoke check on an image without a pre-existing Pairplay installation.'
    }
    $localInstaller = Join-Path $testRoot $installerFile.Name
    Copy-Item -LiteralPath $installerFile.FullName -Destination $localInstaller

    # The installed programs can only resolve binaries from their own package or Windows.
    $env:PATH = "$env:WINDIR\System32;$env:WINDIR"
    $setupFlags = $silentFlags + @('/SP-', '/NOCANCEL', '/MERGETASKS=!virtualdisplay', '/RESTARTEXITCODE=3010', "/DIR=`"$installDir`"")
    $consentLog = Join-Path $logs 'setup-without-consent.log'
    $withoutConsent = Start-Process -FilePath $localInstaller -WorkingDirectory $testRoot -Wait -PassThru -ArgumentList (
        $setupFlags + @("/LOG=`"$consentLog`""))
    if ($withoutConsent.ExitCode -eq 0 -or (Test-Path -LiteralPath $installDir) -or
        -not (Select-String -LiteralPath $consentLog -SimpleMatch 'Silent setup requires /ACCEPTWEBVIEW2TERMS' -Quiet)) {
        throw 'Silent setup without WebView2 consent did not stop before installing Pairplay.'
    }

    $install = Start-Process -FilePath $localInstaller -WorkingDirectory $testRoot -Wait -PassThru -ArgumentList (
        $setupFlags + @('/ACCEPTWEBVIEW2TERMS', "/LOG=`"$setupLog`""))
    if ($install.ExitCode) { throw "Pairplay Setup failed ($($install.ExitCode)). See $setupLog." }
    if (-not (Select-String -LiteralPath $setupLog -SimpleMatch 'The optional Virtual Display Driver task was skipped.' -Quiet)) {
        throw 'The install log did not confirm the driver task was skipped.'
    }
    $reinstallLog = Join-Path $logs 'reinstall.log'
    $reinstall = Start-Process -FilePath $localInstaller -WorkingDirectory $testRoot -Wait -PassThru -ArgumentList (
        $setupFlags + @('/ACCEPTWEBVIEW2TERMS', "/LOG=`"$reinstallLog`""))
    if ($reinstall.ExitCode) { throw "Pairplay reinstall failed ($($reinstall.ExitCode)). See $reinstallLog." }

    $registeredVersion = Get-ItemPropertyValue -LiteralPath $uninstallKey -Name DisplayVersion
    if ($registeredVersion -ne $Version -or -not (Test-Path -LiteralPath $shortcut -PathType Leaf)) {
        throw 'Setup did not create the expected Windows uninstall entry and Start menu shortcut.'
    }
    $installedExe = Join-Path $installDir $AppExecutable
    $shell = New-Object -ComObject WScript.Shell
    if ($shell.CreateShortcut($shortcut).TargetPath -ne $installedExe) {
        throw 'The Pairplay Start menu shortcut does not point to the installed app.'
    }

    foreach ($file in @($AppExecutable, "$AppExecutable.build.json", 'LICENSE', 'README.md', 'THIRD-PARTY-NOTICES.md', 'AUDIO-NOTICES.txt', 'NATIVE-SOURCE-NOTICES.txt')) {
        Assert-SameFile (Join-Path $app $file) (Join-Path $installDir $file)
    }
    $root = Split-Path -Parent $PSScriptRoot
    Assert-SameFile (Join-Path $root 'LICENSE') (Join-Path $installDir 'licenses\Pairplay-GPL-3.0.txt')
    Assert-SameFile (Join-Path $root 'NOTICE') (Join-Path $installDir 'PAIRPLAY-NOTICE.txt')
    Assert-SameTree (Join-Path $app 'sender') (Join-Path $installDir 'sender')
    Assert-SameTree $licenses (Join-Path $installDir 'licenses')
    $installedLicenses = Join-Path $installDir 'licenses'
    $agreement = Get-Content -LiteralPath (Join-Path $installedLicenses 'Microsoft-WebView2-Agreement.txt') -Raw
    if ($agreement -notmatch 'SmartScreen collects and sends end-user information' -or
        $agreement -notmatch 'MICROSOFT SOFTWARE LICENSE TERMS' -or
        -not (Test-Path -LiteralPath (Join-Path $installedLicenses 'Virtual-Display-Driver-LICENSE.txt') -PathType Leaf)) {
        throw 'Missing Microsoft WebView2 or Virtual Display Driver terms.'
    }
    if (-not (Select-String -LiteralPath (Join-Path $installDir 'SOURCE.txt') -SimpleMatch "/releases/tag/v$Version" -Quiet)) {
        throw 'Setup did not include the matching source download location.'
    }
    $inputs = Get-Content -LiteralPath (Join-Path $installDir 'installer-inputs.json') -Raw | ConvertFrom-Json
    if ($inputs.version -ne $Version -or $inputs.webView2.kind -ne 'Evergreen Standalone x64' -or
        -not $inputs.webView2.installerVersion -or
        $inputs.webView2.sha256 -notmatch '^[0-9a-f]{64}$' -or
        $inputs.webView2.endUserTermsSha256 -ne (Get-FileHash -LiteralPath (Join-Path $installedLicenses 'Microsoft-WebView2-End-User-Terms.html')).Hash -or
        $inputs.webView2.distributionTermsSha256 -ne (Get-FileHash -LiteralPath (Join-Path $installedLicenses 'Microsoft-WebView2-Distribution-Terms.html')).Hash) {
        throw 'Invalid bundled WebView2 receipt or license files.'
    }

    $sender = Join-Path $installDir 'sender\MirrorMe.Sender.exe'
    $probe = & $sender --self-check-displays
    if ($LASTEXITCODE -ne 0 -or ($probe | ConvertFrom-Json).status -ne 'ok') {
        throw 'The installed, self-contained AirPlay sender failed its display-selection self-check.'
    }
    & $lifecycle -Executable $installedExe -TestDirectory (Join-Path $testRoot 'profile') -Cycles 1
} finally {
    $env:PATH = $pathBefore
    if (Test-Path -LiteralPath $uninstaller -PathType Leaf) {
        $uninstall = Start-Process -FilePath $uninstaller -WorkingDirectory $testRoot -Wait -PassThru -ArgumentList (
            $silentFlags + @("/LOG=`"$uninstallLog`""))
        if ($uninstall.ExitCode) { throw "Pairplay uninstall failed ($($uninstall.ExitCode)). See $uninstallLog." }
        if ((Test-Path -LiteralPath $installDir) -or (Test-Path -LiteralPath $uninstallKey) -or (Test-Path -LiteralPath $shortcut)) {
            throw 'The uninstaller left an application directory, uninstall entry, or Start menu shortcut.'
        }
    }
    Remove-Item -LiteralPath $testRoot -Recurse -Force
}

Write-Host 'PASS: consent guard, one-file setup and reinstall, packaged licenses, installed sender and GUI, and uninstall.'
