# Recorded status — 2026-12-07

**Languages:** English | [Русский](STATUS.ru.md)

This records the published alpha.3 and historical alpha.1 evidence. The verified alpha.3 results are recorded below. The alpha.3 profile is a per-user install with no elevation, no driver installation, and use of an already configured extended display. Its dedicated installer checks and hardware evidence are tracked separately from alpha.1.

## Published alpha.1

[v0.1.0-alpha.1](https://github.com/ru-stepanov/pairplay/releases/tag/v0.1.0-alpha.1) was published from commit `14b594effaca2926f58e542756a0f887d098eb29`. Tagged run [47680402380](https://github.com/ru-stepanov/pairplay/actions/runs/47680402380) passed its publication jobs. It verified the admin-based installer, source and license gates, install/reinstall, GUI/sender startup, uninstall, draft-asset download, SHA-256 integrity and public asset availability.

The published installer, `Pairplay-Setup-x64-0.1.0-alpha.1.exe`, was 338,950,244 bytes with SHA-256 `01238dc67d7a4d1bc25d33523a9edc2ed6699564cccc65350b41e3d47edf88a8`. The release page had ten assets; the recorded independent public-download check returned HTTP 200 and all nine advertised hashes matched GitHub asset digests. The build record sets `cleanWindowsOfflineTested=false`, `driverInstallTested=false`, and `hardwareVerified=false`. Alpha.1 requests administrator privileges and contains an optional driver installation task; this is historical alpha.1 behavior.

## Windows packaging and tests

Windows run [47678923775](https://github.com/ru-stepanov/pairplay/actions/runs/47678923775), commit `e370be0`, passed on GitHub-hosted Windows Server 2025. It built the full MirrorMe-based GUI/native receiver and self-contained x64 sender from pinned sources and patches. Seven native tests, receiver process/protocol tests, audio decoder tests, Windows DLL import checks, sender process tests, four WinPlay capture regressions, Go tests and 70 frontend tests passed. Two GUI/receiver launch-and-quit cycles passed without orphan processes.

The run also verified complete app/native/sender source and license collection, installer generation, install with WebView2 terms acceptance, payload/license bytes, sender self-check, installed GUI startup, uninstall, source artifact tests, inventory and hashes. No driver was installed and no firewall/security policy was changed. The tagged workflow repeated release checks, tested reinstall, redownloaded and verified draft assets, then published them. These checks are packaging/CI evidence, not physical interoperability.

The record also documents a source-build fix after an earlier run failed because the audio import report was missing; the existing audio tests were run before source collection. Earlier frontend checks were made sequential to avoid upstream test-server port collisions. Historical patch whitespace warnings remained; patch application and verification passed.

## Field and installation evidence still missing

No physical Mac/iPhone test, rendered AirPlay frame, virtual-display capture, display-unplug test, or receiver-direction hardware acceptance has been performed. The sender prototype transmits SDR video at 30 fps without audio. Successful network writes do not establish rendered playback.

A clean, disconnected Windows 11 installation without an existing WebView2 runtime is untested. The WebView2 runtime was present on CI. The optional driver package and catalog signatures were checked, but driver installation, virtual monitor creation/capture/removal were not exercised. The alpha.1 installer is unsigned; bundled Microsoft and driver signatures are independently checked.

Historical local discovery failed when the local interface rejected mDNS multicast; independent Windows CI discovery passed. Enterprise firewall/inbound/multicast behavior remains untested. Pairplay must not change firewall rules or request elevation to bypass such policy.

## v0.1.0-alpha.3 — per-user profile

The alpha.3 profile is separate from alpha.1. Its GUI, receiver and sender install per user without elevation; it does not install or modify a display driver; virtual-display selection uses only a monitor already configured in Windows. WebView2 setup remains per-user. Its successful tagged run is recorded below; hardware acceptance remains unverified.

See [release gates](RELEASE.md) and [hardware plan](HARDWARE-TEST.md). Do not describe alpha.1 as no-admin or claim hardware acceptance for either version.

## Alpha.2 candidate failure and alpha.3 correction — 2026-12-07

The alpha.2 tag was not published. Run [47782367025](https://github.com/ru-stepanov/pairplay/actions/runs/47782367025) built the app, complete source and installer, and installed/reinstalled/uninstalled without elevation, but failed the application Quit check. A notification-icon registration failure left a tray control window without its message loop. Current source keeps that loop alive even without an icon, requests destruction on the owning thread, and adds a real Windows window-message regression test. Lifecycle checks now wait for UI readiness and tolerate an absent user startup registry key.

Alpha.3 passed its complete tagged run and was published; see the verified publication record below. Its installer check uses the Windows normal-user token in the interactive profile, verifies that administrator membership is disabled and HKLM writes are denied, and checks installation, reinstall, payload/documents, sender, GUI shutdown and uninstall. This is not a physical Mac test or a clean/offline missing-WebView2 test.


## Verified alpha.3 publication — 2026-12-07

[Release alpha.3](https://github.com/ru-stepanov/pairplay/releases/tag/v0.1.0-alpha.3) was published from `15002cce0d206761ab1236f3471343414e39bc09`. [Run 47787950541](https://github.com/ru-stepanov/pairplay/actions/runs/47787950541) passed the full build, Windows tests, source/license checks, per-user install/reinstall, sender self-check, GUI startup/Quit and uninstall. The interactive normal-user token check explicitly confirmed disabled administrator membership and denied HKLM writes. The publication job redownloaded all assets, verified SHA-256 hashes and public availability.

Installer: `Pairplay-Setup-x64-0.1.0-alpha.3.exe`, 338,843,871 bytes; SHA-256 `b90f73c743f27f94fce9dd63383a791cae5d5ada13a7c4a6858078d5ea890603`. This supersedes the pending-candidate wording above. Installation is per user; no display driver is installed or modified. Extension requires an existing configured display.

Physical Mac/iPhone interoperability, virtual-display capture and clean offline Windows without WebView2 remain untested. The Pairplay installer is unsigned. This is an experimental release, not hardware acceptance.

## Alpha.4 field diagnosis — 2026-12-07

The user's MacBook Air (MacBookAir10,1) answered an HTTP `/info` request on AirPlay port 7000 with 200/AirTunes and answered a direct DNS-SD `_airplay._tcp.local` query sent to its explicitly supplied LAN IPv4 address. Pairplay alpha.3 discovery failed before enumeration: no interface accepted the multicast join; an independent socket probe returned Windows error 10042. A multicast query requesting a unicast response timed out. These checks requested discovery metadata only and did not start pairing or screen capture. No VPN/firewall/security setting was changed. Alpha.4 adds an explicit-IP discovery path for this failure mode; video rendering is still unverified.

## Verified alpha.4 publication — 2026-12-07

[Alpha.4](https://github.com/ru-stepanov/pairplay/releases/tag/v0.1.0-alpha.4) was published from `87e433b997675222dbeedaad00bef64d3e9c2e79`. Both jobs in [run 47831391591](https://github.com/ru-stepanov/pairplay/actions/runs/47831391591) passed: full Windows build/tests, complete source and licenses, non-admin install/reinstall/startup/Quit/uninstall, Russian installer language default and preservation on English reinstall, release redownload/hashes and public availability. The frontend suite passed 72 tests. The direct-discovery worker self-check validates local addresses, parses a real HTTP/binary-plist fixture and rejects audio-only devices; it never captures a display. Local browser review passed 37 scenarios, including Russian settings/cast screens and keyboard/focus/accessibility checks. Its reproducible fixture updates are retained in the test-only follow-up patch; they do not alter the published executable.

`Pairplay-Setup-x64-0.1.0-alpha.4.exe`: 338,856,112 bytes; SHA-256 `b276ffaf5833627c0e0f1e38308196d60c3cdb4d5968614b357a509089ca5193`.

The explicit-IP path reads AirPlay `/info` over TCP port 7000 and pins the target to the entered local IPv4, avoiding multicast/UDP discovery. Receivers on nonstandard ports still require automatic discovery. Later physical-Mac probes stopped receiving `/info`/DNS-SD responses, so the new executable's discovery and video rendering on that Mac remain unaccepted. No pairing or screen capture was started. Clean offline/missing-WebView2 installation and physical virtual-display capture remain untested; setup is unsigned.

## Installed alpha.4 discovers a physical Mac — 2026-12-07

The installed alpha.4 sender was checked against the user's current MacBook LAN address, with discovery commands only. With VPN enabled, Windows had a more-specific VPN route overriding the directly connected Wi-Fi subnet; direct AirPlay info requests timed out. The user manually disconnected VPN. The overriding routes disappeared, and the same installed sender's explicit-IP discovery returned `ready`, model `MacBookAir10,1`, `canMirror=true`, AirPlay port 7000 and one Windows display, exit code 0. No firewall, VPN policy or route was changed by Pairplay or the diagnostic commands. Automatic mDNS still failed its multicast join; explicit-IP discovery is the verified path in this environment. This confirms physical-device discovery only, not pairing, video rendering or extension.

## First confirmed Windows-to-Mac image — 2026-12-07

The installed alpha.4 sender discovered the physical MacBook Air by its current explicit LAN IPv4 address with VPN disconnected, selected the only supported Windows display, and received an explicit start command. It reported `connecting` then `streaming`. During the bounded live test the user confirmed that the Windows desktop appeared on the MacBook. The test sent Stop and the sender exited with code 0. No firewall, routing or VPN settings were changed by the app; the user had disconnected VPN manually.

This is positive physical evidence for selected existing-display Windows-to-native-macOS AirPlay video in this environment, with user-observed rendering. It does not verify extended/virtual-display capture, receiver direction, audio, unplug recovery, sustained performance, or VPN-enabled operation. Automatic mDNS still fails on this Windows machine; the successful test used explicit-IP discovery. The original build-record hardware flag remains a historical build-time record, not a description of this later field test.

## Alpha.5 field follow-up — 2026-12-07

The main window lacked a discoverable navigation control for sending: alpha.5 adds the existing Cast this PC action to its footer, exposing the existing receiver list, local-IP lookup and display selector without using the tray. 37 local browser scenarios and the 53 receiver UI tests passed after this change.

Reverse-direction field checks are NOT accepted: the installed native receiver reported ready and listened on all IPv4 interfaces; the user confirmed a successful TCP connection from the Mac to its current control port. The Mac did not browse the PC through normal DNS-SD. A bounded diagnostic unicast announcement of the receiver's actual public metadata made its AirPlay name visible to the Mac's dns-sd browser, but neither an AirPlay-only nor a paired AirPlay/RAOP announcement made it appear in macOS Screen Mirroring. Resolution/TXT information from the Mac is still needed. This is not evidence that reverse playback works, and the successful TCP check does not verify video/audio data ports. Firewall settings and network policies were not changed.

A separate bounded Windows-to-Mac diagnostic again streamed successfully, then stopped with exit 0. It logged hardware H.264 initialization failure HRESULT 0x8000FFFF and fallback to Microsoft software H.264 at 1920x1080, 30 fps, 6 Mbps. The user reported jerky playback. Software encoding is a candidate contributor; actual frame pacing, decode latency and a driver-level cause have not been measured. Alpha.5 does not claim to fix playback smoothness or reverse discovery.

## Alpha.5 publication and local update — 2026-12-07

Tagged [run 47847119206](https://github.com/ru-stepanov/pairplay/actions/runs/47847119206) passed both build and publish jobs for commit `5d90e0e`. [Release alpha.5](https://github.com/ru-stepanov/pairplay/releases/tag/v0.1.0-alpha.5) is public. Installer size 338,859,141 bytes; SHA-256 `f937706942d2bcf6606d1f4b50b1f146b94fe74fecb042c1db064b8ea05cf649`. The complete downloaded installer hash matched; the local per-user update exited 0 and installed metadata reported alpha.5. Computer Use verified the Russian main-window Cast this PC button and opened its actual receiver/IP form. Automatic search in that live GUI also reported multicast discovery unavailable.

The Mac's later `dns-sd -L` lookup returned no endpoint or TXT while diagnostic announcements were maintained for three minutes. This narrows the negative reverse-direction field result to service discovery/resolution; it does not prove a specific macOS protocol incompatibility or that firewall policy is the sole cause. Diagnostic publishers finished and no network/security setting was changed. Alpha.5 fixes the sender navigation only; reverse discovery and jerky playback remain unresolved.
