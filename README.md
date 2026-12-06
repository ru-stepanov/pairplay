# Pairplay

Pairplay is an experimental Windows AirPlay application based on the pinned MirrorMe project. The intended Windows x64 alpha combines its existing receiver and GUI with a sender that can explicitly select a physical or virtual display. It is intended to work with the native macOS AirPlay Receiver, without a Mac companion app.

**Experimental alpha:** [Windows x64 downloads and SHA-256 checksums](https://github.com/ru-stepanov/pairplay/releases/tag/v0.1.0-alpha.1). Windows packaging CI has passed full application/source verification, installation, startup and uninstall. Tagged releases repeat these checks before publishing the installer together with its matching source. Clean Windows 11 installation without internet and physical Mac, iPhone, virtual-display and rendered-frame acceptance remain unverified. See [status](docs/STATUS.md).

## Windows installer

The installer targets Windows 11 22H2 or later, x64, with Media Foundation, and requests administrator privileges. Standard non-N/KN editions provide it; N/KN installations must have the required Media Feature Pack provisioned separately. Setup rejects systems missing the required media components. It is designed to carry the application, sender, Microsoft WebView2 Runtime installer, notices, and an optional signed Virtual Display Driver package so that installation does not require a network download. Building it does require downloading pinned build inputs. Its offline behavior remains to be verified on a clean Windows machine. For silent installation, review and accept the bundled Microsoft WebView2 Runtime license and pass `/ACCEPTWEBVIEW2TERMS`.

Select the optional driver only if you want to try an extended Windows desktop. In Windows display settings, enable an extended monitor and select that display in Pairplay before starting capture. Driver installation can require a restart. Setup reports a driver failure separately; Pairplay may already be installed. Uninstalling Pairplay leaves shared WebView2 and the virtual display driver in place; manage those separately in Windows because other applications may use them.

On the Mac, enable AirPlay Receiver and use the same IPv4 LAN. Display sharing exposes the entire selected screen, including notifications. Explicit selection is designed to stop if the chosen display disappears, rather than switch to the primary display. This behavior and actual virtual-display compatibility still need hardware acceptance. Do not disable firewall protections to make discovery work.

## Sender prototype

For development, Windows 11 22H2+, x64, Git, Node 24 and .NET SDK 8.0.426 are required; the first build downloads locked dependencies.

```powershell
git clone --recurse-submodules https://github.com/ru-stepanov/pairplay.git
cd pairplay
./scripts/Build-Prototype.ps1
./scripts/Test-Prototype.ps1
```

The sender is built under `build/mirror-me/build/bin/sender`. Keep the directory together. The prototype sends SDR video at 30 fps without audio. See [hardware test](docs/HARDWARE-TEST.md) for the acceptance procedure. Discovery alone does not start capture; successful sender network writes do not prove that the Mac rendered frames.

## Further information

- [Release preparation and acceptance](docs/RELEASE.md)
- [Actual checks and blockers](docs/STATUS.md)
- [Source and redistribution inventory](docs/PROVENANCE.md)
- [Changelog](CHANGELOG.md)
- [Pinned upstream versions](upstream-lock.json)

Pairplay's new source is GPL-3.0-or-later; inherited components retain their own licenses. The combined native receiver has GPL dependencies, and the separate WinPlay-based sender is GPL-3.0-or-later. Full notices and matching corresponding source must accompany a distribution; see [provenance](docs/PROVENANCE.md).
