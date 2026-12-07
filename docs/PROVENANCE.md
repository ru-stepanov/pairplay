# Source provenance and redistribution

**Languages:** English | [Русский](PROVENANCE.ru.md)

This inventory separates the published administrator-installed alpha.1 from the no-admin scope requested for the following release. It describes source and component provenance; it does not independently prove what any installer contains. Compare exact installer, source, hashes and notices before redistribution.

| Component | Source, role and license | Distribution notes |
|---|---|---|
| Pairplay | New integration, patches and installer recipes; GPL-3.0-or-later per project `LICENSE`/`NOTICE`. | Preserve the exact repository revision, patches, scripts, instructions and notices. |
| MirrorMe GUI/app | Wails/Go GUI, tray, configuration and front end; upstream's own app sources are MIT, Copyright Burke Holland. | Pinned `burkeholland/mirror-me` commit `19bbbdb4ce2206156fc5d370a1548f68af1a9348`. Preserve source and MIT notices. |
| MirrorMe native receiver | Receiver protocol code is derived from libuxplay; the combined native executable and its linked components have separate terms, including GPL and LGPL. | libuxplay 1.73.6 commit `437f37514257d9cb513ac7fbdee743b4da85852e` per upstream notices. Preserve the matching receiver source, local modifications, media/protocol source archives, build recipes, file-level notices and relinking materials. MirrorMe's app MIT grant does not relicense its combined receiver. |
| MirrorMe sender / WinPlay | Self-contained sender wrapper plus WinPlay Core/Capture; WinPlay GPL-3.0-or-later and retains LGPL-3.0-or-later doubletake FairPlay credit. | WinPlay commit `76c130aa7a61ae19f7d40f763ed2181136b83cc2`, recorded in `sender/dependency.json`. Preserve source archive, Pairplay/upstream patches, wrapper, license/third-party notices, locked NuGet inputs, .NET runtime materials and build instructions. |
| WebView2 Runtime | Microsoft's Evergreen Standalone x64 installer is included by the published alpha.1; the development source status records 294,666,976 bytes for that input. | Microsoft's separate terms apply. Record exact version/hash for each installer. The v0.1.0-alpha.2 profile uses a non-elevated per-user runtime setup if needed. Microsoft machine-level updater activity is outside Pairplay. See [Microsoft distribution guidance](https://learn.microsoft.com/en-us/microsoft-edge/webview2/concepts/distribution#offline-deployment). |
| Virtual Display Driver 26.12.2 | Separate MIT-licensed signed driver package, optional in published alpha.1; not Pairplay source. | Tag `26.12.2`, commit `d2ad2d565a740b47db2f890fdd31b3e65e6952e7`; ZIP SHA-256 `cbd79708437d8b431343f602e48cc80806f6d0238930adaa5e0f5ca26c2f18ce`; corresponding source archive SHA-256 `f42fa95283694c62c74400fa0e9e46d8fc6327a22178e3b9a4e9c69e8ce2491e`. Alpha.1 source inventory includes driver source/license. The v0.1.0-alpha.2 profile omits the driver package and uses only a virtual/extended monitor already configured in Windows. |
| Research references | UxPlay (GPL-3.0) at `dcbeb072d537521037d9a3f99e9ce00cf0a93b71`; open-airplay (GPL-3.0) at `1e879a982df78b630a005fcee3ce278a56b3181d`. | Inspected for protocol/design context; not linked or copied into Pairplay according to the reviewed build path. Their clone presence is not reuse. |

## Release source and notice scope

The published alpha.1 installer distributes the GUI/app, native receiver, sender, WebView2 runtime installer, and optional driver package. Its tagged workflow uploaded matching source, notices, build receipts and hashes. The tag-specific checks are documented in [status](STATUS.md); they do not prove physical device behavior or a clean offline Windows install.

For v0.1.0-alpha.2, keep the full GUI/receiver/sender and WebView2 redistribution materials but omit the driver installer. Provide exact Pairplay/MirrorMe/receiver/WinPlay source and changes, locked dependencies, build inputs/instructions, corresponding source and license notices, and hashes for the complete installer. The user's previously installed driver remains outside Pairplay's package and is not modified. Keep Microsoft runtime version and terms recorded per candidate.

The full receiver has obligations beyond MirrorMe's root MIT license; the sender and Pairplay modifications also have GPL source obligations. Do not infer the full installer's license from any one component. Check every redistributed component's original license and source availability. This inventory is not a legal opinion.
