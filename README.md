# pairplay

Windows AirPlay application in development. Target: native macOS AirPlay Receiver with no Mac companion software; mirror or extend a desktop in either direction.

**Current milestone is a sender technical prototype, not a finished bidirectional app.** It reuses pinned MirrorMe/WinPlay code and adds explicit physical/virtual display selection. Video is SDR, 30 fps, no audio. The MirrorMe GUI and receiver remain available in the pinned source; this milestone builds only its sender helper. No GUI rewrite.

## Build and check

Windows 11 22H2+, x64, Git, Node 24 and **.NET SDK 8.0.426** are required. The first build downloads locked dependencies. A supported active unrotated DXGI output is needed for capture.

```powershell
git clone --recurse-submodules https://github.com/ru-stepanov/pairplay.git
cd pairplay
./scripts/Build-Prototype.ps1
./scripts/Test-Prototype.ps1
```

Builds in `build/mirror-me` without modifying the submodule. Keep that folder for inspection; move it before repeating a fresh build. Output: `build/mirror-me/build/bin/sender/MirrorMe.Sender.exe`. Keep its whole sender directory together. Build receipts, source archives, original notices and dependency inputs remain under `build/mirror-me/build/native-sender/source`. This is a development build, not an approved release bundle.

## Try Windows → Mac

Enable the built-in AirPlay Receiver on the Mac; both machines must be on the same IPv4 LAN. Allow connections from your Windows PC using the Mac's AirPlay access settings. Do not disable your firewall.

1. Run the helper with `--list-displays`. Pick an entry with `supported: true`; copy its opaque `id`.
2. Run the helper without arguments. Enter `{"protocol":1,"commandName":"discover"}` and wait for `ready`. Copy the complete chosen target object from `targets`.
3. Run `MirrorMe.Sender.exe --display <id>` with the chosen ID. Enter `{"protocol":1,"commandName":"start","target":TARGET}` replacing TARGET with that full object. This explicitly shares the entire selected screen, including notifications.
4. If `pairing` is requested, enter `{"protocol":1,"commandName":"pin","pin":"1234"}` using the code shown on the Mac. Never put PINs in command arguments or saved logs.
5. Enter `{"protocol":1,"commandName":"stop"}` to stop; closing stdin also stops the helper. Discovery alone never captures. `streaming` proves completed network writes, not rendered Mac frames.

For extension, separately install the signed [Virtual Display Driver](https://github.com/VirtualDrivers/Virtual-Display-Driver/releases/tag/26.12.2), add one monitor and choose **Extend these displays** in Windows Settings. Select that monitor explicitly in step 1. Pairplay does not install or bundle the driver. Its actual DXGI capture compatibility must be checked on the target machine. Explicit selection fails if the monitor disappears; it never falls back to primary. Starting the helper without a display ID retains MirrorMe's primary-display behavior for GUI compatibility.

## Architecture and evidence

- [Architecture](docs/ARCHITECTURE.md)
- [Actual checks and blockers](docs/STATUS.md)
- [Pinned upstream versions](upstream-lock.json)
- [Source and license review](docs/PROVENANCE.md)
- [Physical Mac/virtual-display acceptance test](docs/HARDWARE-TEST.md)
- [Agent and commit rules](AGENTS.md)

MirrorMe's maintainers report physical Mac playback for their upstream sender. Pairplay's modifications require their own physical test. There is no claim here that the complete product, reverse direction, or extended display has passed hardware acceptance.

## Licenses

Pairplay's new source is GPL-3.0-or-later; inherited source retains its original notices. MirrorMe's own application source is MIT, its combined receiver has GPL dependencies, and WinPlay sender is GPL-3.0-or-later with further notices. See LICENSE, the pinned submodule and docs/PROVENANCE.md. Preserve corresponding sources and notices before distributing binaries.
