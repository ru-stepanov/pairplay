# Pairplay provenance and license notes

Reviewed the local source checkouts on 2026-12-04. Pairplay's shipped casting path is limited to the MirrorMe sender wrapper and its pinned, patched WinPlay fork, built with MirrorMe's `scripts/build-sender.ps1`. It does **not** build MirrorMe's AirPlay receiver, link libuxplay/UxPlay, or bundle Virtual Display Driver.

## Components used by Pairplay

| Component | Use in Pairplay | License and provenance |
|---|---|---|
| MirrorMe sender wrapper | Pairplay's desktop-casting wrapper/host and build recipe use the sender portion of MirrorMe. The sender is a separate `MirrorMe.Sender.exe` helper; it is not the MirrorMe receiver. | MirrorMe root `LICENSE` is MIT, Copyright 2025 Burke Holland. Preserve its license and relevant copyright notices for reused MirrorMe code. Upstream local checkout: `work/upstream/mirror-me`, commit `19bbbdb4ce2206156fc5d370a1548f68af1a9348`, [repository](https://github.com/burkeholland/mirror-me). |
| WinPlay Core and Capture | The helper integrates the pinned WinPlay Core and Capture sources with Pairplay/MirrorMe's patch; it does not use WinPlay's tray app or CLI. | GPL-3.0-or-later, copyright Dinesh Dhotrad. Exact source commit: `76c130aa7a61ae19f7d40f763ed2181136b83cc2`, recorded in `sender/dependency.json`; `sender/winplay.patch` documents local modifications. WinPlay's FairPlay credits include LGPL-3.0-or-later doubletake provenance. Preserve the upstream `LICENSE`, `THIRD_PARTY_NOTICES.md`, source archive, patch, wrapper source, and build inputs. [WinPlay repository](https://github.com/dineshdhotrad/WinPlay). |
| Sender dependencies | NuGet packages and .NET runtime/reference materials required by the sender build. | The checked-in `sender/packages.lock.json` and the sender source-build output record versions and source inputs. Preserve each component's own full license and third-party notices. MirrorMe's sender documentation specifically calls these out; the root MIT license does not relicense them. |
| Virtual Display Driver | An external signed driver install is required only for Pairplay's extended-display mode. The driver is installed separately and is not included in Pairplay's sender build or bundle. | Its source project is MIT (Copyright 2024 Virtual Display). Pairplay does not copy or redistribute its driver source based on the reviewed materials. Local checkout: `work/upstream/Virtual-Display-Driver`, commit `dc71c439285e29959c10c7597387a713bebdb42d`, [repository](https://github.com/VirtualDrivers/Virtual-Display-Driver). Its MIT license does not apply to Pairplay simply because users install the separate driver. |

## Projects inspected as references only

These local clones were inspected for design, protocol behavior, or provenance. The reviewed Pairplay sender path does not link their code, and neither is a Pairplay component:

| Project | License evidence | Reviewed checkout |
|---|---|---|
| [open-airplay](https://github.com/parsakhaz/open-airplay) | Root `LICENSE` is GNU GPL version 3. `NOTICE` identifies a separate UxPlay receiver engine and its runtime dependencies. | `work/upstream/open-airplay`, commit `1e879a982df78b630a005fcee3ce278a56b3181d` |
| [UxPlay](https://github.com/FDH2/UxPlay) | Root `LICENSE` is GNU GPL version 3; individual files/dependencies have their own licenses, including MIT llhttp and separately licensed code. | `work/upstream/UxPlay`, commit `dcbeb072d537521037d9a3f99e9ce00cf0a93b71` |

The presence of these clones in the research workspace is not code reuse. Pairplay does not link UxPlay or libuxplay in the described sender build. The separate WinPlay component has its own GPL terms and FairPlay credits; do not infer its license from UxPlay.

## Source and distribution constraints

For a distributed Pairplay sender, preserve and provide the corresponding sender source materials needed by the applicable GPL terms: the exact WinPlay revision, the MirrorMe/Pairplay sender wrapper source, the patch, build scripts and instructions, dependency locks and required package/runtime sources, plus all applicable license and copyright notices. The MirrorMe sender guide says its ordinary development build receipt starts with `distributionApproved=false`; a successful build or an upstream source archive alone does not establish that the distributed sender's corresponding-source package and notices are complete. Check the actual release bundle and its source package together before release.

This scope concerns the distributed **sender** and its inputs. It does not characterize Pairplay's separate application components as GPL merely because the sender is built or shipped alongside them. The external Virtual Display Driver remains a separately installed prerequisite, not part of that sender source package.
