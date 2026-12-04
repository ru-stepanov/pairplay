# Windows to Mac acceptance test

Record the Pairplay commit, Windows and macOS versions, GPU and driver versions, virtual display driver version, monitor layout, and test date. Record pass, fail, or untested for each step. Use distinguishable, nonsensitive windows on the two desktops.

1. Enable the Mac's built-in AirPlay Receiver. Use two devices on the same IPv4 LAN. Discover the Mac and select it. Confirm discovery alone leaves the Mac idle.
2. Select the Windows primary display and start. If prompted, enter the code displayed on the Mac. Move a window on the primary display and verify the same movement appears on the Mac. Stop and confirm the Mac exits the stream.
3. Use a signed Virtual Display Driver installation to add one monitor and choose **Extend these displays** in Windows Settings. Place a window marked **SECOND** on the virtual monitor and leave a window marked **PRIMARY** on the physical monitor. Identify the virtual monitor in Pairplay's display list and select it explicitly.
4. Start sharing and move the SECOND window and pointer for 30 seconds. Verify the Mac shows the virtual desktop and its changes while PRIMARY remains visible only on the physical screen. Check the pointer on a monitor positioned to the left of the primary if that layout is supported. A successful sender write alone does not establish this result.
5. Disable the selected virtual monitor during the stream. Verify capture stops, an error is surfaced, and PRIMARY never appears on the Mac. Restore the virtual monitor and confirm streaming requires a new selection and an explicit start.
6. During a fresh share, disconnect the network. Confirm the sender reports a failure. Reconnect, start another share, stop it from Pairplay, and confirm the helper exits and the Mac returns to its desktop.

If extension fails, record whether Windows shows the extended monitor, whether Pairplay lists it, whether the sender opens the selected DXGI output, and whether a frame becomes visible on the Mac. This distinguishes driver, capture, and receiver failures.
