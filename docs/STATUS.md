# Verified status — 2026-12-04

This is the initial sender prototype milestone; the full bidirectional product is incomplete.

## Build

- Official .NET SDK 8.0.426 installed locally in the development workspace (no system SDK update).
- Unmodified pinned MirrorMe sender built successfully with its own build-sender.ps1.
- Pairplay scripts/Build-Prototype.ps1 successfully built the patched self-contained x64 sender from pinned MirrorMe 19bbbdb4ce2206156fc5d370a1548f68af1a9348 and WinPlay 76c130aa7a61ae19f7d40f763ed2181136b83cc2.
- Build inputs, dependency archives, full notices and receipts retained in build/mirror-me/build/native-sender/source. Executable is build/mirror-me/build/bin/sender/MirrorMe.Sender.exe (103591220 bytes on this build).
- Build emitted three whitespace warnings for blank context lines in the nested patch; it applied and the exact upstream patch verification succeeded.

## Tests

- Display resolution self-check: PASS (requested secondary selected; absent secondary rejected without fallback).
- Pairplay process display regressions: 4 PASS (self-check, incomplete option, conflicting IDs, missing display rejected before network/capture).
- Actual DXGI enumeration: PASS, one supported active physical 1920×1080 display. No virtual/second display was present.
- Sol's missing-display invocation: rejected with exit 1 before network connection.
- Upstream process suite: 3 PASS, 2 FAIL. EOF, invalid protocol and unsupported command passed. Discovery and discovery cancellation failed because no network interface accepted the mDNS multicast join. This is an unresolved local network/environment blocker, not a passing compatibility test.
- WinPlay.Capture.Tests: 4 PASS, 0 FAIL, 0 SKIP. These use in-memory regression inputs, not desktop video.
- GitHub Actions on Windows: SUCCESS for implementation commit 837b0e4 and test commit 4f62c1b. Latest run https://github.com/ru-stepanov/pairplay/actions/runs/47341712799 completed successfully; 4 Pairplay display-process tests, 5 upstream worker tests (including multicast discovery/cancellation), and 4 capture regressions passed. The local multicast failure remains unresolved despite the independent CI pass.
- CI emitted a deprecation warning for setup-dotnet@v4/setup-node@v4 using Node 20 actions forced to Node 24 by GitHub; the jobs still passed. Update action versions before that compatibility support is removed.

## Hardware and remaining work

No physical Mac/iPhone test, no rendered AirPlay frames, no virtual driver installation, no virtual-display capture, and no display-unplug test were performed. MirrorMe upstream reports physical Mac playback for its original sender; Pairplay does not inherit that acceptance automatically.

The full MirrorMe GUI/native receiver was not built here: Go, CMake and the required UCRT compiler were absent. This milestone deliberately builds only the existing sender and preserves GUI source. Receiver integration, Mac → Windows mirror/extend, UI display selection, audio and packaging remain future work.

Before device acceptance, resolve multicast discovery on the test LAN, provide a Mac with native AirPlay Receiver and an active extended virtual monitor, then follow HARDWARE-TEST.md. Do not weaken endpoint/firewall policy to make a test green. No binary release is approved.
