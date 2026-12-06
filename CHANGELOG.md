# Changelog

## v0.1.0-alpha.1 — 2026-12-06

### Added

- Experimental selected-display sender based on MirrorMe and WinPlay. An explicitly selected display is designed to stop capture if it disappears instead of falling back to the primary display.
- Full application and Windows x64 installer with a bundled WebView2 Standalone Runtime and an optional signed virtual-display driver.
- Source, notice and release-verification procedures for the application, receiver, sender and installer prerequisites.

### Limitations

- Windows 11 22H2+ x64 with Media Foundation is required; N/KN editions need the Media Feature Pack provisioned separately. Windows Server CI verified the full build, installation, app startup and uninstall. Clean offline Windows 11 installation, physical Mac/iPhone playback, virtual-display capture, unplug behavior and reverse-direction modes remain unverified. Pairplay's installer is unsigned.
- The sender prototype sends SDR video at 30 fps without audio. Successful network writes alone do not establish rendered playback.
