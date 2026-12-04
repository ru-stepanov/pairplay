[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$source = Join-Path $root 'build/mirror-me'
$failures = @()
& node --test (Join-Path $root 'tests/displays.test.mjs')
if ($LASTEXITCODE -ne 0) { $failures += 'Display selection regressions' }
& node --test (Join-Path $source 'sender/tests/worker.test.mjs')
if ($LASTEXITCODE -ne 0) { $failures += 'Sender process tests (mDNS requires multicast)' }
& dotnet test (Join-Path $source 'build/native-sender/vendor/tests/WinPlay.Capture.Tests') -c Release
if ($LASTEXITCODE -ne 0) { $failures += 'Capture regression tests' }
if ($failures.Count) { throw "Failed: $($failures -join '; ')" }
