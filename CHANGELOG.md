# Changelog

## v0.1.0-alpha.1 — in preparation

### Added

- Experimental selected-display sender based on MirrorMe and WinPlay. An explicitly selected display is designed to stop capture if it disappears instead of falling back to the primary display.
- Full application and offline Windows x64 installer preparation, including a bundled WebView2 Runtime installer and an optional signed virtual-display driver.
- Source, notice and release-verification procedures for the application, receiver, sender and installer prerequisites.

### Limitations

- Windows 11 22H2+ x64 with Media Foundation is required; N/KN editions need the Media Feature Pack provisioned separately. Full release build and clean offline installation remain unverified. Physical Mac and iPhone playback, virtual-display capture, unplug behavior and reverse-direction modes have not been accepted on hardware.
- The sender prototype sends SDR video at 30 fps without audio. Successful network writes alone do not establish rendered playback.
