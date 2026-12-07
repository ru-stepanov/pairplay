# Architecture and installation constraints

**Languages:** English | [Русский](ARCHITECTURE.ru.md)

## Product shape

Pairplay reuses the pinned MirrorMe Windows app: Wails/Go GUI, tray, configuration and native AirPlay receiver. The integrated sender can send a selected Windows display to the built-in macOS AirPlay Receiver. The complete GUI exposes both outgoing cast and incoming receive flows. Both directions are in the packaged app, but physical interoperability is not yet accepted.

The published alpha.1 used an administrator-based installer with an optional signed Virtual Display Driver task. The v0.1.0-alpha.3 profile is a per-user application install, does not request elevation, and does not install or modify any display driver. It relies on an already configured Windows extended desktop if the user wants to select a virtual display. Existing driver setup remains under the user's/administrator's separate control.

## Sender path and display safety

Sender path: explicit monitor-interface identity → matching DXGI adapter/output → Desktop Duplication → cursor composition → Media Foundation H.264 → WinPlay encrypted AirPlay transport → Mac receiver. Pairing and DPAPI credential storage retain upstream behavior. Enumerating displays and discovering AirPlay targets do not start capture.

A selected monitor ID is a SHA-256 derived from its Windows monitor interface path, not a reorderable index. Reject ambiguous cloned desktops and unsupported rotation. Revalidate before capture and while reading frames; monitor removal, access loss or stream failure stops sharing. An explicit selection must never silently fall back to primary. The GUI selector is **Display to share**.

An already active virtual monitor may be enumerated and selected. Enumeration does not prove that Desktop Duplication supports its adapter, and Pairplay must not install, update, remove, enable or reconfigure the driver. If monitor setup requires administrator rights, that setup is outside the Pairplay app flow.

## Per-user install and network policy

The next setup must install the app under the current user without elevation. Bundle the complete GUI/receiver/sender and the signed Microsoft WebView2 Evergreen Standalone installer as needed. If WebView2 is missing, any runtime setup must stay per-user and must not elevate. Verify this on a clean account and with a runtime already present.

Pairplay must not create or alter Windows Firewall rules, enable services, change security policy, or request elevation to make networking work. Existing enterprise or local firewall policies may block inbound receiver traffic; network controls may block mDNS multicast discovery. A successful per-user install only proves installation, not that both AirPlay directions can connect.

## Full-app acceptance gates

Before claiming a working bidirectional release, verify both flows in the full GUI: Windows → Mac with a physical display and a pre-existing extended display; and Mac/iPhone → Windows through the native receiver. Test stop, pairing, network rejection/loss, selected-display removal and recovery. Verify install/uninstall and WebView2 setup as a non-admin user; never change network policy or install a new display driver for these checks.

The published alpha.1 installer and CI results are historical evidence for that administrator-based candidate. They do not prove the next per-user package or physical-device compatibility. See [status](STATUS.md), [release gates](RELEASE.md), [hardware plan](HARDWARE-TEST.md) and [provenance](PROVENANCE.md).
