# Windows ↔ Mac/iPhone hardware acceptance plan

**Languages:** English | [Русский](HARDWARE-TEST.ru.md)

This is the field-test procedure, not a report of completed tests. Record Pairplay version/commit, Windows/macOS/iOS versions, GPU and driver versions, monitor layout, network policy, account type and date. Capture only distinguishable, nonsensitive test windows. Mark each result pass, fail, or untested.

## Install checks for the per-user release

1. On a clean standard Windows account, install Pairplay without elevation or UAC. Verify the app, GUI, receiver and sender are present and launch. The installer must not create/change firewall rules or install/alter a display driver.
2. Repeat on a machine that has the previous alpha.1 all-users copy. Confirm the new per-user copy installs and runs separately without replacing or removing the older copy. Record how each copy is launched and uninstalled.
3. Test WebView2 absent and already present. Runtime setup must not elevate. Record whether WebView2 is installed per-user or already available machine-wide; Microsoft updater activity is separate from Pairplay.
4. If the machine already has a configured virtual/extended display, confirm Pairplay lists it and can select it. Do not install or enable a driver for this test. If no extended display exists, mark that scenario untested; do not install one.
5. Test install, repair/reinstall, restart handling and uninstall as a standard user. Confirm existing display driver and machine-wide WebView2 are left intact. Record any operation that prompts for admin.

## Windows → Mac

6. Enable the Mac's built-in AirPlay Receiver; connect both devices to the same IPv4 LAN. Verify discovery alone leaves the Mac idle. Select the Windows physical display in the GUI's **Display to share** control, start, pair if asked, move a test window, and verify actual rendered frames on Mac. Stop and confirm Mac returns to idle.
7. If an extended display was already configured before the test, select it explicitly and verify Mac renders that desktop and pointer while the physical primary remains only on Windows. Do not treat listing the display or sender network writes as proof of rendered frames.
8. Remove/disable the selected monitor during sharing. Capture must stop with a visible error and must not switch to primary. Restore it and verify an explicit new selection/start is needed. Test network loss and user stop/restart.

## Mac/iPhone → Windows

9. Enable Pairplay's receiver in the same GUI. Send AirPlay from a physical Mac and iPhone/iPad where available. Confirm the Windows PC is discoverable, pairing/access works, Windows renders live frames, stop returns to idle, and reconnect requires an explicit action.
10. Test both directions within one install: receive Mac/iPhone mirroring, stop receiving, then send Windows → Mac; also exercise the reverse order. Ensure stopping one direction does not leave helper processes or start the other direction silently.
11. Test a rejected connection, wrong/expired pairing code, network loss and receiver shutdown. Record whether the UI exposes the issue and recovers without replacing stable identity or pairing data.

## Network-policy checks

12. Run discovery and receiver checks on an ordinary home LAN and, where available, a managed network that blocks inbound connections or mDNS multicast. Pairplay must not change firewall rules, enable services, request elevation, or recommend disabling protections. Record a network-policy block as a limitation, separate from installer failure.

## Results record

- Pairplay version/commit and installer SHA-256:
- Windows / macOS / iOS versions; GPU/driver:
- Standard-user account and WebView2 state:
- Existing extended-display/driver state (no changes made):
- LAN and firewall/multicast policy:
- Windows → Mac results / rendered-frame evidence:
- Mac/iPhone → Windows results / rendered-frame evidence:
- Install, coexistence, repair, uninstall results:
- Remaining failures/blockers:

Current field evidence in [STATUS.md](STATUS.md) reports no physical Mac/iPhone or rendered-frame acceptance. Keep these items pending until fresh results are recorded.
