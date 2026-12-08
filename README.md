# Pairplay

English · [Русский](README.ru.md)

Pairplay sends a Windows display to the built-in AirPlay Receiver on a Mac. It also lets a Windows PC receive AirPlay from an iPhone, iPad or Mac. The app uses MirrorMe's tray interface and supports explicit display selection. Physical-device compatibility is still under test. [Verification status](docs/STATUS.md)

## Install on Windows

1. Download **Pairplay-Setup-x64-0.1.0-alpha.7.exe** and check its SHA-256 against the published checksums. [Alpha.7 release](https://github.com/ru-stepanov/pairplay/releases/tag/v0.1.0-alpha.7)
2. Open the installer normally from your Windows account. Choose English or Russian and review the WebView2 terms. Setup installs Pairplay under `%LOCALAPPDATA%\Programs\Pairplay` without administrator rights. It includes Microsoft's signed, offline WebView2 x64 runtime installer for systems that need it.
3. Open **Pairplay** from your Start menu. Choose English or Русский in the application settings. The installer language is the initial default; your later choice is saved. You can uninstall Pairplay from **Settings → Apps → Installed apps** in the same Windows account.

Use Windows 11 x64, version 22H2 or later, with Media Foundation available. Windows N editions need the Media Feature Pack supplied by Windows. The Pairplay installer is unsigned, and Windows may show an unknown-publisher warning. Alpha.1 was an all-users install. Alpha.4 can coexist with it and leaves the earlier app and any existing display driver in place.

## Share a Windows display with a Mac

1. Connect the PC and Mac to the same IPv4 LAN. On the Mac, enable **AirPlay Receiver** and allow the Windows computer to connect.
2. Open **Cast this PC** in Pairplay. If automatic discovery fails, enter the local IPv4 address of the Mac and use **Find by IP**. Choose the Mac, select a screen in **Display to share**, then click **Start casting**. Enter the code from the receiver if prompted.
3. To show a separate desktop on the Mac, select an existing second Windows display configured as **Extend these displays**. This can be a physical monitor or a virtual monitor already set up on the PC. Pairplay installs no display driver. With one active screen, it can mirror that screen.
4. Click **Stop casting** to end the session. Everything visible on the selected screen, including notifications, is shared. The sender currently provides SDR video at 30 fps without desktop audio.

## Receive AirPlay on Windows

Open the receiver in the Pairplay tray app and check its advertised PC name. On the Apple device, open **Screen Mirroring** and select that name. Discovery uses multicast DNS. Existing firewall or network policies may block discovery or inbound connections.

## Build and verification

For the sender prototype, install Git, Node.js 24 and .NET SDK 8.0.426. Run from PowerShell:

```powershell
git clone --recurse-submodules https://github.com/ru-stepanov/pairplay.git
cd pairplay
./scripts/Build-Prototype.ps1
./scripts/Test-Prototype.ps1
```

The full release builds the GUI, receiver, sender and installer. Its checks exercise per-user installation, reinstall and removal. Rendering on a physical AirPlay receiver requires a separate device test. [Release process](docs/RELEASE.md) · [Hardware checklist](docs/HARDWARE-TEST.md) · [Architecture](docs/ARCHITECTURE.md)

Pairplay's integration is licensed under GPL-3.0-or-later. Upstream components retain their own licenses. [Changes](CHANGELOG.md) · [Notice](NOTICE) · [Component provenance](docs/PROVENANCE.md)
