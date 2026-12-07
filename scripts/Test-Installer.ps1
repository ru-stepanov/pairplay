#Requires -Version 7.2
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Installer,
    [Parameter(Mandatory)][string]$AppDirectory,
    [Parameter(Mandatory)][string]$AppExecutable,
    [Parameter(Mandatory)][string]$LicenseDirectory,
    [Parameter(Mandatory)][string]$LifecycleScript,
    [Parameter(Mandatory)][string]$LogDirectory,
    [Parameter(Mandatory)][string]$Version,
    [string]$ProjectRoot = (Split-Path -Parent $PSScriptRoot)
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = [Security.Principal.WindowsPrincipal]::new($identity)
if ($principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Run this installer smoke test under a non-elevated Windows account.'
}

$systemWriteDenied = $false
try {
    $machineSoftware = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey('SOFTWARE', $true)
    if ($machineSoftware) { $machineSoftware.Dispose() }
} catch [UnauthorizedAccessException] { $systemWriteDenied = $true } catch [System.Security.SecurityException] { $systemWriteDenied = $true }
if (-not $systemWriteDenied) { throw 'The test token can write to machine-wide Software; it is not a standard-user context.' }
Write-Host 'PASS: administrator membership disabled and machine-wide registry writes denied.'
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
$temp = [IO.Path]::GetTempPath()
$testRoot = (New-Item -ItemType Directory -Path (Join-Path $temp ('Pairplay setup smoke ' + [Guid]::NewGuid()))).FullName
$installDir = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'Programs\Pairplay'
$uninstaller = Join-Path $installDir 'unins000.exe'
$shortcut = Join-Path ([Environment]::GetFolderPath('Programs')) 'Pairplay.lnk'
$uninstallSubkey = 'Software\Microsoft\Windows\CurrentVersion\Uninstall\{ACD90E6F-8D7F-4F47-AA3C-9820A1D987A5}_is1'
$uninstallKey = "HKCU:\$uninstallSubkey"
$machineKey = "HKLM:\$uninstallSubkey"
$machineShortcut = Join-Path ([Environment]::GetFolderPath('CommonPrograms')) 'Pairplay.lnk'
$machineVersion = Get-ItemPropertyValue -LiteralPath $machineKey -Name DisplayVersion -ErrorAction SilentlyContinue
$machineLinkHash = if (Test-Path -LiteralPath $machineShortcut) { (Get-FileHash -LiteralPath $machineShortcut).Hash }
$setupLog = Join-Path $logs 'setup.log'
$uninstallLog = Join-Path $logs 'uninstall.log'
$silentFlags = @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART')
$pathBefore = $env:PATH
$setupAttempted = $false

try {
    if ((Test-Path -LiteralPath $uninstallKey) -or (Test-Path -LiteralPath $shortcut) -or (Test-Path -LiteralPath $installDir)) {
        throw 'Run the installer smoke check in a profile without a pre-existing per-user Pairplay installation.'
    }
    $localInstaller = Join-Path $testRoot $installerFile.Name
    Copy-Item -LiteralPath $installerFile.FullName -Destination $localInstaller

    # The installed programs can only resolve binaries from their own package or Windows.
    $env:PATH = "$env:WINDIR\System32;$env:WINDIR"
    $setupFlags = $silentFlags + @('/SP-', '/NOCANCEL', '/RESTARTEXITCODE=3010')
    $consentLog = Join-Path $logs 'setup-without-consent.log'
    $withoutConsent = Start-Process -FilePath $localInstaller -WorkingDirectory $testRoot -Wait -PassThru -ArgumentList (
        $setupFlags + @("/LOG=`"$consentLog`""))
    if ($withoutConsent.ExitCode -eq 0 -or (Test-Path -LiteralPath $installDir) -or
        -not (Select-String -LiteralPath $consentLog -SimpleMatch 'Silent setup requires /ACCEPTWEBVIEW2TERMS' -Quiet)) {
        throw 'Silent setup without WebView2 consent did not stop before installing Pairplay.'
    }

    $setupAttempted = $true
    $install = Start-Process -FilePath $localInstaller -WorkingDirectory $testRoot -Wait -PassThru -ArgumentList (
        $setupFlags + @('/LANG=russian', '/ACCEPTWEBVIEW2TERMS', "/LOG=`"$setupLog`""))
    if ($install.ExitCode) { throw "Pairplay Setup failed ($($install.ExitCode)). See $setupLog." }
    $languageFile = Join-Path ([Environment]::GetFolderPath('ApplicationData')) 'MirrorMe\install-language'
    if ((Get-Content -LiteralPath $languageFile -Raw) -ne 'ru') { throw 'Russian setup did not set the app default language.' }
    $reinstallLog = Join-Path $logs 'reinstall.log'
    $reinstall = Start-Process -FilePath $localInstaller -WorkingDirectory $testRoot -Wait -PassThru -ArgumentList (
        $setupFlags + @('/LANG=english', '/ACCEPTWEBVIEW2TERMS', "/LOG=`"$reinstallLog`""))
    if ($reinstall.ExitCode) { throw "Pairplay reinstall failed ($($reinstall.ExitCode)). See $reinstallLog." }

    if ((Get-Content -LiteralPath $languageFile -Raw) -ne 'ru') { throw 'Reinstall changed the existing language default.' }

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
    $root = (Resolve-Path -LiteralPath $ProjectRoot).Path
    Assert-SameFile (Join-Path $root 'LICENSE') (Join-Path $installDir 'licenses\Pairplay-GPL-3.0.txt')
    Assert-SameFile (Join-Path $root 'NOTICE') (Join-Path $installDir 'PAIRPLAY-NOTICE.txt')
    $projectDocs = Join-Path $installDir 'docs\Pairplay'
    foreach ($document in @('README.md', 'README.ru.md', 'CHANGELOG.md', 'CHANGELOG.ru.md', 'NOTICE', 'NOTICE.ru.md', 'LICENSE')) {
        Assert-SameFile (Join-Path $root $document) (Join-Path $projectDocs $document)
    }
    Assert-SameTree (Join-Path $root 'docs') (Join-Path $projectDocs 'docs')
    Assert-SameTree (Join-Path $app 'sender') (Join-Path $installDir 'sender')
    Assert-SameTree $licenses (Join-Path $installDir 'licenses')
    $installedLicenses = Join-Path $installDir 'licenses'
    $agreement = Get-Content -LiteralPath (Join-Path $installedLicenses 'Microsoft-WebView2-Agreement.txt') -Raw
    if ($agreement -notmatch 'SmartScreen collects and sends end-user information' -or
        $agreement -notmatch 'MICROSOFT SOFTWARE LICENSE TERMS') {
        throw 'Missing Microsoft WebView2 terms.'
    }
    if (Get-ChildItem -LiteralPath $installDir -Recurse -File | Where-Object Name -Match 'MttVDD|Install-VirtualDisplay|Virtual-Display-Driver-LICENSE') {
        throw 'Unexpected virtual driver payload in the application.'
    }
    if (-not (Select-String -LiteralPath (Join-Path $installDir 'SOURCE.txt') -SimpleMatch "/releases/tag/v$Version" -Quiet)) {
        throw 'Setup did not include the matching source download location.'
    }
    $inputs = Get-Content -LiteralPath (Join-Path $installDir 'installer-inputs.json') -Raw | ConvertFrom-Json
    if ($inputs.version -ne $Version -or $inputs.installScope -ne 'currentUser' -or $inputs.webView2.kind -ne 'Evergreen Standalone x64' -or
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
} catch {
    $failure = $_
    try {
        $diagnostics = Join-Path $logs 'lifecycle-diagnostics.log'
        Get-ChildItem -LiteralPath $testRoot -Recurse -File -Filter '*.jsonl' | ForEach-Object {
            "File: $($_.FullName)" | Add-Content -LiteralPath $diagnostics
            Get-Content -LiteralPath $_.FullName | Add-Content -LiteralPath $diagnostics
        }
    } catch { Write-Warning 'Could not retain lifecycle diagnostics.' }
    throw $failure
} finally {
    $env:PATH = $pathBefore
    if ($setupAttempted -and (Test-Path -LiteralPath $uninstaller -PathType Leaf)) {
        $uninstall = Start-Process -FilePath $uninstaller -WorkingDirectory $testRoot -Wait -PassThru -ArgumentList (
            $silentFlags + @("/LOG=`"$uninstallLog`""))
        if ($uninstall.ExitCode) { throw "Pairplay uninstall failed ($($uninstall.ExitCode)). See $uninstallLog." }
        if ((Test-Path -LiteralPath $installDir) -or (Test-Path -LiteralPath $uninstallKey) -or (Test-Path -LiteralPath $shortcut)) {
            throw 'The uninstaller left an application directory, uninstall entry, or Start menu shortcut.'
        }
    }
    $resolvedTemp = (Resolve-Path -LiteralPath $temp).Path.TrimEnd('\') + '\'
    $resolvedTestRoot = (Resolve-Path -LiteralPath $testRoot).Path
    if ($resolvedTestRoot.StartsWith($resolvedTemp, [StringComparison]::OrdinalIgnoreCase)) {
        Remove-Item -LiteralPath $resolvedTestRoot -Recurse -Force
    }
}

$machineVersionAfter = Get-ItemPropertyValue -LiteralPath $machineKey -Name DisplayVersion -ErrorAction SilentlyContinue
$machineLinkHashAfter = if (Test-Path -LiteralPath $machineShortcut) { (Get-FileHash -LiteralPath $machineShortcut).Hash }
if ($machineVersionAfter -ne $machineVersion -or $machineLinkHashAfter -ne $machineLinkHash) {
    throw 'Setup modified a machine-wide Pairplay registration or shortcut.'
}
Write-Host 'PASS: non-elevated consent, per-user install/reinstall and uninstall, packaged licenses, and installed sender and GUI.'
