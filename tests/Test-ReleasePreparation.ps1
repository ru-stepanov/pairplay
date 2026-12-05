#requires -Version 7.2
[CmdletBinding()]
param([string]$PreparationScript = (Join-Path $PSScriptRoot '../scripts/Prepare-Release.ps1'))
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$root = Split-Path -Parent $PSScriptRoot
$fixture = Join-Path ([IO.Path]::GetTempPath()) ('pairplay-prepare-' + [guid]::NewGuid())
try {
    New-Item -ItemType Directory -Path "$fixture/scripts", "$fixture/upstream" -Force | Out-Null
    Copy-Item $PreparationScript "$fixture/scripts/Prepare-Release.ps1"
    Copy-Item "$root/patches" "$fixture/patches" -Recurse
    foreach ($name in @('upstream-lock.json', 'NOTICE', 'LICENSE')) { Copy-Item "$root/$name" $fixture }
    & git clone --quiet --no-hardlinks "$root/upstream/mirror-me" "$fixture/upstream/mirror-me"
    if ($LASTEXITCODE) { throw 'Fixture clone failed.' }

    & "$fixture/scripts/Prepare-Release.ps1" -ReleaseVersion '1.2.3-alpha.4'
    $app = "$fixture/build/release-app"
    $packager = Get-Content "$app/scripts/package-source-release.ps1" -Raw
    if (-not $packager.Contains('$sourceTag = "v1.2.3-alpha.4"')) { throw 'Source kit does not use the requested release tag.' }
    if (-not (Get-Content "$app/SOURCE.txt" -Raw).Contains('/releases/tag/v1.2.3-alpha.4')) { throw 'Installed source pointer has the wrong release tag.' }
    if ((Get-FileHash "$root/LICENSE").Hash -ne (Get-FileHash "$app/PAIRPLAY-LICENSE.txt").Hash) { throw 'Pairplay GPL license was not preserved.' }
    $changes = @(& git -C $app status --porcelain)
    if ($LASTEXITCODE -or $changes.Count) { throw 'Prepared source is not a clean frozen commit.' }

    $rejected = $false
    try { & "$fixture/scripts/Prepare-Release.ps1" -ReleaseVersion '1.2.3-alpha.4' }
    catch { $rejected = $_.Exception.Message.Contains('already exists') }
    if (-not $rejected) { throw 'Preparation overwrote or failed to reject an existing source tree.' }
    $rejected = $false
    try { & "$fixture/scripts/Prepare-Release.ps1" -ReleaseVersion '1.2.3/unsafe' }
    catch { $rejected = $true }
    if (-not $rejected) { throw 'Unsafe release version was accepted.' }
    Write-Host 'PASS: requested release identity, GPL license, frozen source, overwrite and invalid-version guards.'
} finally {
    if (Test-Path $fixture) { Remove-Item $fixture -Force -Recurse }
}
