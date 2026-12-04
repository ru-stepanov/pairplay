# Architecture decision: reuse the sender before integrating the app

2026-12-04, reviewed by actual gpt-6.2-astra architect; implementation delegated to actual gpt-6.2-sol, provenance to actual gpt-6-luna. Root integrates and verifies.

MirrorMe is the app foundation: existing Wails/Go GUI, tray, configuration and native receiver. Keep it as a commit-pinned submodule. Pairplay changes live in a reproducible patch and are applied to a separate build checkout. This first milestone builds only the existing C# sender, avoiding an unrelated GUI/native-toolchain rebuild.

Sender path: explicit monitor-interface identity → matching DXGI adapter/output → Desktop Duplication → cursor composition → Media Foundation H.264 → existing WinPlay encrypted AirPlay transport → native macOS receiver. Pairing and atomic DPAPI credential storage remain upstream behavior. No capture is started by display enumeration or discovery.

The monitor identifier is a SHA-256 of the Windows monitor interface path, not a reorderable numeric index. Reject ambiguous cloned desktops and unsupported rotation. Revalidate before capture and while acquiring frames; display replacement, access loss and stream failures stop the session. Explicit selection never falls back to primary. Preserve legacy primary behavior only for unchanged upstream GUI callers.

Windows extension requires an active virtual monitor supplied by an independently installed signed IddCx driver. Pairplay selects its DXGI output; listing a virtual monitor does not prove Desktop Duplication supports that adapter. No driver implementation or automatic privileged installation is part of this milestone.

For Mac → Windows, reuse MirrorMe's existing native receiver. UxPlay is a fallback/reference, not an additional runtime yet. macOS itself must expose the receiver as an extended screen; verify that separately. Neither reverse mirroring nor reverse extension has been accepted in Pairplay yet.

open-airplay is a reference for selected-display capture, not the chosen sender: its documented physical target is Apple TV, while MirrorMe reports Mac testing. This is upstream evidence, not Pairplay acceptance. Do not route through a custom Mac receiver or a browser stream.

Next gates: run the hardware matrix; then wire the existing GUI to the new display enumeration/selection, build the receiver/app and validate both Mac-originated modes. Audio, 60 fps, packaging and public release follow proven video interoperability. CI builds/tests the sender and does not simulate physical acceptance.
