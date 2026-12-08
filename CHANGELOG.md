# Changelog

**Languages:** English | [Русский](CHANGELOG.ru.md)

## v0.1.0-alpha.1 — 2026-12-06

### Added

- Experimental selected-display sender based on MirrorMe and WinPlay; explicit selection is designed to stop if the selected display disappears instead of falling back to primary.
- Full MirrorMe-based GUI/native receiver and sender in the Windows x64 installer.
- Microsoft WebView2 Standalone Runtime and an optional signed Virtual Display Driver installation task.
- Matching source, notices, build receipts, SHA-256 checksums and tagged release verification.

### Known limits

- Alpha.1 setup requests administrator privileges and can install the optional driver. It is not the per-user/no-driver profile described for alpha.3.
- Supported target is Windows 11 22H2+ x64 with Media Foundation. Unprovisioned N/KN editions need the Media Feature Pack separately.
- Sender sends SDR video at 30 fps without audio. Physical Mac/iPhone rendering, virtual-display capture, unplug behavior and receiver-direction interoperability were not tested.
- Clean offline Windows installation remains untested. The Pairplay installer is unsigned.

## v0.1.0-alpha.3 — per-user/no-driver release profile

- Install the full GUI, native receiver and sender per user without elevation; keep the English GUI and provide bilingual installer/documentation.
- Do not install or modify a display driver. Use only a virtual/extended display already configured in Windows.
- Preserve a pre-existing all-users alpha.1 install, existing display driver and machine-wide WebView2.
- Do not change firewall or other network/security policy. Existing policy can block discovery and inbound receiver access.
- Physical-device rendering and clean offline/missing-WebView2 checks remain disclosed acceptance work, separate from automated alpha publication gates.

See [release checks and exact assets](docs/RELEASE.md) and [recorded status](docs/STATUS.md).

## v0.1.0-alpha.4 — discovery and language fixes

- Add discovery of an explicitly entered local IPv4 receiver without a multicast-group join; no screen capture starts until the user selects a display and starts casting.
- Provide English/Russian application controls with a saved language choice and the installer language as the first-launch default.
- Keep normal-user installation, source/license verification and existing display-selection safeguards.
- Physical-device rendering remains an acceptance check; a successful discovery response alone does not prove video playback.

## v0.1.0-alpha.6 — 2026-12-08

- Try the next ranked hardware H.264 encoder when activation of an earlier candidate fails, rather than immediately using software. Release attempted/unvisited activation references and constructor resources on failure.
- Preserve software fallback when no hardware encoder activates. Media-type setup and runtime failures retain their existing handling; this is not a general GPU-driver repair.
- The real local probe skipped the failing NVIDIA MFT and encoded 90/90 synthetic 1080p frames at 30 fps using Intel Quick Sync. Mac playback smoothness for this version still needs a field test. Reverse Mac-to-Windows discovery remains unresolved.

## v0.1.0-alpha.7 — 2026-12-08

- Reuse a bounded pool of NV12 hardware-encoder input buffers. Preserve logical frame length, clear returned buffers, and return dropped/consumed/queued-on-stop buffers once.
- Local 20-second capture A/B retained 602 encoded frames: generation-2 collections fell from 200 to 0; CPU time from 3.375 to 2.312 seconds; output gaps above 50 ms from 19 to 5. The 95th-percentile gap remained around 47 ms. This is local evidence, not proof of smooth playback on Mac.
- Reverse discovery remains unresolved; explicit Wi-Fi-only DNS-SD registration did not resolve on the Mac despite complete local Windows resolution. No network/security setting was changed.
