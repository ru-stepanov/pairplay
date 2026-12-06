# Windows x64 alpha release

`v0.1.0-alpha.1` is **in preparation**. Do not publish binaries until the release candidate, its matching source and notices, and the available test evidence have been reviewed together. A qualified alpha can be published with the untested scenarios disclosed; full acceptance and a stable release require the separate checks below. An automated build is evidence of the checks it ran, not hardware acceptance.

## Candidate and artifacts

The intended candidate is an administrator-installed, offline-capable Windows 11 22H2+ x64 setup with Media Foundation containing the existing MirrorMe-based GUI and native receiver, the self-contained sender, Microsoft WebView2 Runtime offline installer and an optional signed Virtual Display Driver. The build machine needs network access to fetch build inputs; a supported, provisioned target machine should not need it for installation. Setup checks for required Media Foundation system DLLs and rejects systems where they are absent. Windows N/KN editions require the Media Feature Pack to be provisioned separately; its installation is not bundled or verified here. The driver is optional and requires its own acceptance. WebView2 and the driver are shared prerequisites and Pairplay uninstall leaves them installed.

Retain the setup executable; matching complete application/native and sender corresponding source and relinking materials; Pairplay repository source and patches; exact virtual-driver source and license; all applicable notices; build receipts; and SHA-256 hashes binding the assets. Record the exact WebView2 installer version, hash and redistribution terms. Confirm all artifacts belong to the same frozen commit. See [PROVENANCE.md](PROVENANCE.md) for the inventory and its limitations.

For silent setup, review and accept the bundled Microsoft WebView2 Runtime license and supply `/ACCEPTWEBVIEW2TERMS`.

## Alpha publication gates

- A successful Windows release build of the frozen commit, including frontend, native receiver and sender tests, source verification and installer generation. Investigate any failed or skipped check and retain logs.
- Inspect the installer and source packages against the inventory; verify hashes, licenses, redistribution rights, GPL/LGPL corresponding-source and relinking materials, and availability of matching source with the binary. Do not treat a development receipt as distribution approval.
- Record all untested scenarios and known limitations in release notes. Verify the tag, source revision, version labels, asset names and hashes agree before publication.

## Full acceptance and stable release gates

- On a clean supported Windows x64 machine with Media Foundation and networking disconnected, install and launch with no existing WebView2 runtime, and test the runtime-already-present case. Verify repair/reinstall, uninstall, restart handling, and that shared prerequisites remain. Record OS version and results.
- In a separate controlled test, opt into the signed driver; record installation, error/restart handling, monitor creation, reinstall and uninstall behavior. Automated checks must not silently install drivers or change firewall/security policy.
- Perform and record the physical device tests in [HARDWARE-TEST.md](HARDWARE-TEST.md), including rendered frames, explicit physical and virtual display selection, selected-display removal and network failure. Test Mac/iPhone receiver and reverse-direction use separately before claiming them.
## Current evidence

Windows run [47562127467](https://github.com/ru-stepanov/pairplay/actions/runs/47562127467) built the full app and passed sender, capture, Go, 70 frontend tests and two GUI/receiver lifecycle cycles. It stopped during source packaging because a required audio test report had not been generated; the corrected workflow now runs those tests. Local preparation and source-integrity tests passed. A successful installer build and installation check remain alpha publication gates; clean offline installation and physical hardware acceptance remain pending. See [STATUS.md](STATUS.md).
