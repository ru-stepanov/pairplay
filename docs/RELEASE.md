# Windows x64 alpha releases

**Languages:** English | [Русский](RELEASE.ru.md)

## v0.1.0-alpha.1 — published

The published [alpha.1 release](https://github.com/ru-stepanov/pairplay/releases/tag/v0.1.0-alpha.1) is an experimental administrator-installed Windows x64 package. It includes the full MirrorMe GUI/native receiver and sender, Microsoft WebView2 standalone runtime, and an optional signed Virtual Display Driver task. It may be used for review with that install model. Its exact CI and asset checks are in [STATUS.md](STATUS.md).

Exact tagged artifacts included:

- Installer: `Pairplay-Setup-x64-0.1.0-alpha.1.exe`
- Matching source: `Pairplay-0.1.0-alpha.1-corresponding-source.zip`
- Pairplay project recipes: `Pairplay-0.1.0-alpha.1-project-source.zip`
- Checksums: `SHA256SUMS.txt`

The published installer SHA-256 is `01238dc67d7a4d1bc25d33523a9edc2ed6699564cccc65350b41e3d47edf88a8`. The full release page contains all nine assets and their recorded hashes.

## v0.1.0-alpha.2 — per-user profile

The alpha.2 package is intended to install the full GUI, receiver and sender per user without elevation. It must not install or change a driver. Extended-display sending uses only an already configured Windows extended monitor; if there is none, this mode is unavailable until configured outside Pairplay. The installer and documentation are bilingual, while the GUI remains English.

Alpha.2 can coexist with the earlier all-users alpha.1 installation. Its install/uninstall must not replace or remove alpha.1, a pre-existing driver, or machine-wide WebView2. WebView2 installation, if absent, must remain per-user; an independent machine-level Microsoft updater can manage a shared runtime. Pairplay must not change firewall, multicast, service or other security policy. Existing network policy can block discovery or inbound receiver connections.

The versioned candidate page is [v0.1.0-alpha.2](https://github.com/ru-stepanov/pairplay/releases/tag/v0.1.0-alpha.2); the build/publish workflow is [Release build](https://github.com/ru-stepanov/pairplay/actions/workflows/release-build.yml). The workflow's publication gates are automated source/inventory checks, full GUI/receiver/sender build and tests, corresponding-source/notices collection, installer build and install/startup/uninstall smoke checks, build receipts/hashes, and tagged draft-asset verification before publication. The release assets use:

- `Pairplay-Setup-x64-0.1.0-alpha.2.exe`
- `Pairplay-0.1.0-alpha.2-corresponding-source.zip`
- `Pairplay-0.1.0-alpha.2-project-source.zip`
- `SHA256SUMS.txt` and per-component build records

See the exact tagged workflow and asset checksums for the published outcome. The installer remains an experimental alpha; do not imply physical interoperability merely because these CI gates pass.

## Open acceptance after publication

Physical Mac/iPhone rendering, virtual-display capture on an already configured monitor, monitor unplug, discovery and inbound receiver behavior under managed firewall/multicast policy, clean offline install, and a missing-WebView2 per-user install remain separate acceptance checks. They should be disclosed in release notes/build records, but they are not prerequisites for publishing an honestly labeled alpha once the automated release gates above pass. Follow [HARDWARE-TEST.md](HARDWARE-TEST.md) and update [STATUS.md](STATUS.md) with results.

No release should request admin rights, install a new driver, alter network policy, or silently fall back to another display. If the per-user/no-driver smoke checks fail, do not publish alpha.2 under that description.
