[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$root = Split-Path -Parent $PSScriptRoot
$upstream = Join-Path $root 'upstream/mirror-me'
$source = Join-Path $root 'build/mirror-me'
$lock = Get-Content (Join-Path $root 'upstream-lock.json') -Raw | ConvertFrom-Json
function Checked([string]$program, [string[]]$arguments) {
    & $program @arguments
    if ($LASTEXITCODE -ne 0) { throw "$program failed ($LASTEXITCODE)." }
}
$sdk = & dotnet --version
if ($LASTEXITCODE -ne 0 -or $sdk -ne '8.0.426') { throw 'Use .NET SDK 8.0.426 (see README).' }
$revision = & git -C $upstream rev-parse HEAD
if ($LASTEXITCODE -ne 0 -or $revision -ne $lock.mirrorMe.commit) { throw 'Initialize the pinned MirrorMe submodule first.' }
if (Test-Path $source) { throw 'build/mirror-me already exists. Keep it for inspection or move it before a fresh build.' }
New-Item -ItemType Directory -Force (Join-Path $root 'build') | Out-Null
Checked git @('clone', '--no-hardlinks', '--no-checkout', $upstream, $source)
Checked git @('-C', $source, 'checkout', '--detach', $lock.mirrorMe.commit)
$patch = Join-Path $root 'patches/mirror-me-display.patch'
Checked git @('-C', $source, 'apply', '--check', $patch)
Checked git @('-C', $source, 'apply', $patch)
& (Join-Path $source 'scripts/build-sender.ps1')
if (-not (Test-Path (Join-Path $source 'build/bin/sender/MirrorMe.Sender.exe'))) { throw 'Sender executable missing.' }
Write-Host "Built sender: $source/build/bin/sender/MirrorMe.Sender.exe"
Write-Host 'Development prototype only. Retain build/native-sender/source and all notices.'
