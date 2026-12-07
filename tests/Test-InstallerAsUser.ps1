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
$smoke = Join-Path (Split-Path -Parent $PSScriptRoot) 'scripts\Test-Installer.ps1'
$isAdmin = [Security.Principal.WindowsPrincipal]::new(
    [Security.Principal.WindowsIdentity]::GetCurrent()
).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (!$isAdmin) {
    & $smoke @PSBoundParameters
    return
}
if ($env:GITHUB_ACTIONS -ne 'true' -or $env:RUNNER_ENVIRONMENT -ne 'github-hosted') {
    throw 'Run this test from a standard account. Disposable test accounts are created only on GitHub-hosted Windows runners.'
}

# The hosted runner is elevated. Exercise setup, reinstall and removal under an actual local Users account.
$accountName = 'pp' + [guid]::NewGuid().ToString('N').Substring(0, 14)
$password = ConvertTo-SecureString ('tA!' + [Convert]::ToBase64String(
    [Security.Cryptography.RandomNumberGenerator]::GetBytes(36)) + '7') -AsPlainText -Force
Add-Type -Path (Join-Path $PSScriptRoot 'DesktopAccess.cs')
$desktopAccess = $null
$account = New-LocalUser -Name $accountName -Password $password -Description 'Pairplay installer smoke test'
try {
    $desktopAccess = [PairplayDesktopAccess]::Grant($account.SID.Value)
    $usersGroup = Get-LocalGroup -SID 'S-1-5-32-545'
    if (!(Get-LocalGroupMember $usersGroup | Where-Object SID -EQ $account.SID)) {
        Add-LocalGroupMember $usersGroup -Member $account
    }

    $checkout = (Resolve-Path (Split-Path -Parent $PSScriptRoot)).Path
    $logs = (New-Item -ItemType Directory -Force -Path $LogDirectory).FullName
    $readPaths = @($smoke, $Installer, $AppDirectory, $LicenseDirectory, $LifecycleScript,
        (Join-Path $checkout 'docs')) + @(
        Get-ChildItem -LiteralPath $checkout -File | Where-Object Name -Match '^(README|CHANGELOG|NOTICE|LICENSE)(\.|$)' |
            Select-Object -ExpandProperty FullName
    )
    foreach ($path in $readPaths) {
        $rights = if ((Get-Item -LiteralPath $path).PSIsContainer) { '(OI)(CI)RX' } else { 'RX' }
        & icacls.exe $path /grant "*$($account.SID):$rights" | Out-Null
        if ($LASTEXITCODE) { throw "Could not grant the test account read access to $path." }
    }
    & icacls.exe $logs /grant "*$($account.SID):(OI)(CI)M" | Out-Null
    if ($LASTEXITCODE) { throw "Could not grant the test account write access to $logs." }

    $arguments = @{} + $PSBoundParameters
    foreach ($name in @('Installer','AppDirectory','LicenseDirectory','LifecycleScript')) {
        $arguments[$name] = (Resolve-Path -LiteralPath $arguments[$name]).Path
    }
    $arguments.LogDirectory = $logs
    $request = Join-Path $logs 'smoke-inputs.json'
    $arguments | ConvertTo-Json | Set-Content -LiteralPath $request -Encoding utf8
    $childScript = Join-Path $logs 'run-smoke.ps1'
    @'
param([string]$Smoke)
$ErrorActionPreference = 'Stop'
$root = [Environment]::GetFolderPath('UserProfile')
$env:USERPROFILE = $root
$env:APPDATA = [Environment]::GetFolderPath('ApplicationData')
$env:LOCALAPPDATA = [Environment]::GetFolderPath('LocalApplicationData')
$env:TEMP = $env:TMP = (New-Item -ItemType Directory -Force -Path (Join-Path $env:LOCALAPPDATA 'Temp')).FullName
# The upstream lifecycle test reads this key on startup. A new profile can lack the empty key.
if (!(Test-Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run')) {
    New-Item 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Force | Out-Null
}
Write-Host "Installer smoke account: $([Security.Principal.WindowsIdentity]::GetCurrent().Name)"
$smokeArguments = Get-Content -Raw (Join-Path $PSScriptRoot 'smoke-inputs.json') | ConvertFrom-Json -AsHashtable
& $Smoke @smokeArguments
'@ | Set-Content -LiteralPath $childScript -Encoding utf8

    $credential = [pscredential]::new("$env:COMPUTERNAME\$accountName", $password)
    $stdout = Join-Path $logs 'smoke-stdout.log'
    $stderr = Join-Path $logs 'smoke-stderr.log'
    $child = Start-Process -FilePath (Join-Path $PSHOME 'pwsh.exe') -Credential $credential -LoadUserProfile -UseNewEnvironment `
        -WorkingDirectory $logs -WindowStyle Hidden -Wait -PassThru `
        -ArgumentList "-NoLogo -NoProfile -NonInteractive -File `"$childScript`" `"$smoke`"" `
        -RedirectStandardOutput $stdout -RedirectStandardError $stderr
    Get-Content -LiteralPath $stdout,$stderr
    if ($child.ExitCode) { throw "Standard-user installer smoke failed (exit $($child.ExitCode)). See $logs." }
} finally {
    try { if ($desktopAccess) { $desktopAccess.Dispose() } }
    finally { Remove-LocalUser -SID $account.SID }
}
