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
$isAdmin = [Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)
if (!$isAdmin) { & $smoke @PSBoundParameters; return }
if ($env:GITHUB_ACTIONS -ne 'true' -or $env:RUNNER_ENVIRONMENT -ne 'github-hosted') {
    throw 'Run this test without elevation. A reduced token is created only on the hosted CI runner.'
}
Add-Type -Path (Join-Path $PSScriptRoot 'StandardUserProcess.cs')
$logs = (New-Item -ItemType Directory -Force -Path $LogDirectory).FullName
$arguments = @{} + $PSBoundParameters
foreach ($name in @('Installer','AppDirectory','LicenseDirectory','LifecycleScript')) {
    $arguments[$name] = (Resolve-Path -LiteralPath $arguments[$name]).Path
}
$arguments.LogDirectory = $logs
$arguments | ConvertTo-Json | Set-Content (Join-Path $logs 'smoke-inputs.json')
$child = Join-Path $logs 'run-smoke.ps1'
@'
param([string]$Smoke)
$ErrorActionPreference = 'Stop'
$env:USERPROFILE = [Environment]::GetFolderPath('UserProfile')
$env:APPDATA = [Environment]::GetFolderPath('ApplicationData')
$env:LOCALAPPDATA = [Environment]::GetFolderPath('LocalApplicationData')
$env:TEMP = $env:TMP = (New-Item -ItemType Directory -Force (Join-Path $env:LOCALAPPDATA 'Temp')).FullName
$parameters = Get-Content (Join-Path $PSScriptRoot 'smoke-inputs.json') -Raw | ConvertFrom-Json -AsHashtable
try { & $Smoke @parameters *> (Join-Path $PSScriptRoot 'smoke-output.log'); exit 0 }
catch { $_ | Out-String | Add-Content (Join-Path $PSScriptRoot 'smoke-output.log'); exit 1 }
'@ | Set-Content -LiteralPath $child -Encoding utf8
$code = [PairplayStandardUserProcess]::Run((Join-Path $PSHOME 'pwsh.exe'),
    "-NoLogo -NoProfile -NonInteractive -File `"$child`" `"$smoke`"", $logs)
Get-Content (Join-Path $logs 'smoke-output.log')
if ($code) { throw "Installer verification without administrator rights failed ($code)." }
