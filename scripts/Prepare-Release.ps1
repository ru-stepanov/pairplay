#Requires -Version 7.2
[CmdletBinding()]
param(
    [ValidatePattern('^\d+\.\d+\.\d+(?:-[A-Za-z0-9]+(?:[.-][A-Za-z0-9]+)*)?$')]
    [string]$ReleaseVersion = '0.1.0-alpha.7'
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$root = Split-Path -Parent $PSScriptRoot
$source = Join-Path $root 'build/release-app'
$lock = Get-Content (Join-Path $root 'upstream-lock.json') -Raw | ConvertFrom-Json
function Checked([string]$program, [string[]]$arguments) {
    & $program @arguments
    if ($LASTEXITCODE) { throw "$program failed ($LASTEXITCODE)." }
}
$revision = & git -C (Join-Path $root 'upstream/mirror-me') rev-parse HEAD
if ($LASTEXITCODE -ne 0 -or $revision -ne $lock.mirrorMe.commit) {
    throw 'Initialize the pinned MirrorMe submodule before preparing the release.'
}
if (Test-Path $source) { throw 'build/release-app already exists; preserve or move it before preparing a fresh release.' }
New-Item -ItemType Directory -Force (Join-Path $root 'build') | Out-Null
Checked git @('clone', '--no-hardlinks', '--no-checkout', (Join-Path $root 'upstream/mirror-me'), $source)
Checked git @('-C', $source, 'checkout', '--detach', $lock.mirrorMe.commit)
foreach ($name in @('mirror-me-display.patch', 'release-gui.patch', 'lifecycle-ready.patch', 'receiver-language.patch', 'ui-review.patch', 'sender-entry.patch', 'hardware-encoder.patch', 'hardware-buffer-pool.patch')) {
    $patch = Join-Path $root "patches/$name"
    Checked git @('-C', $source, 'apply', '--check', $patch)
    Checked git @('-C', $source, 'apply', $patch)
}
# Keep the upstream source-completeness gates and point the source archive at this release.
$packager = Join-Path $source 'scripts/package-source-release.ps1'
$text = [IO.File]::ReadAllText($packager)
$oldTag = '$sourceTag = "v$ApplicationVersion-preview.1"'
$oldUrl = '$sourceUrl = "https://github.com/burkeholland/mirror-me/releases/tag/$sourceTag"'
if (-not $text.Contains($oldTag) -or -not $text.Contains($oldUrl)) { throw 'Upstream source release contract changed.' }
$text = $text.Replace($oldTag, ('$sourceTag = "v' + $ReleaseVersion + '"')).Replace($oldUrl, '$sourceUrl = "https://github.com/ru-stepanov/pairplay/releases/tag/$sourceTag"')
[IO.File]::WriteAllText($packager, $text, [Text.UTF8Encoding]::new($false))
Copy-Item (Join-Path $root 'NOTICE') (Join-Path $source 'PAIRPLAY-NOTICE.txt')
Copy-Item (Join-Path $root 'LICENSE') (Join-Path $source 'PAIRPLAY-LICENSE.txt')
[IO.File]::WriteAllText((Join-Path $source 'SOURCE.txt'),
    "Pairplay $ReleaseVersion corresponding source and installer recipes:`nhttps://github.com/ru-stepanov/pairplay/releases/tag/v$ReleaseVersion`n",
    [Text.UTF8Encoding]::new($false))
Checked git @('-C', $source, 'add', '--all')
Checked git @('-C', $source, '-c', 'user.name=Pairplay Build', '-c', 'user.email=build@users.noreply.github.com', 'commit', '-m', 'feat: apply Pairplay release patches')
Write-Host "Prepared clean frozen application source: $source"
