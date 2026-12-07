using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Runtime.InteropServices;
using System.Security.AccessControl;
using System.Security.Principal;

public sealed class PairplayDesktopAccess : IDisposable
{
    private readonly List<Tuple<IntPtr, byte[]>> originals = new List<Tuple<IntPtr, byte[]>>();
    private const uint Dacl = 4;

    public static PairplayDesktopAccess Grant(string sid)
    {
        var access = new PairplayDesktopAccess();
        try
        {
            // CreateProcessWithLogonW requires explicit access to the inherited GUI desktop.
            access.Add(GetProcessWindowStation(), sid, 0x000F037F);
            access.Add(GetThreadDesktop(GetCurrentThreadId()), sid, 0x000F01FF);
            return access;
        }
        catch { access.Dispose(); throw; }
    }

    private void Add(IntPtr handle, string sid, int rights)
    {
        if (handle == IntPtr.Zero) throw new Win32Exception(Marshal.GetLastWin32Error());
        uint information = Dacl;
        uint length;
        GetUserObjectSecurity(handle, ref information, null, 0, out length);
        if (length == 0) throw new Win32Exception(Marshal.GetLastWin32Error());
        var original = new byte[length];
        if (!GetUserObjectSecurity(handle, ref information, original, length, out length))
            throw new Win32Exception(Marshal.GetLastWin32Error());
        var descriptor = new CommonSecurityDescriptor(false, false, original, 0);
        descriptor.DiscretionaryAcl.AddAccess(AccessControlType.Allow, new SecurityIdentifier(sid),
            rights, InheritanceFlags.None, PropagationFlags.None);
        var updated = new byte[descriptor.BinaryLength];
        descriptor.GetBinaryForm(updated, 0);
        originals.Add(Tuple.Create(handle, original));
        if (!SetUserObjectSecurity(handle, ref information, updated))
            throw new Win32Exception(Marshal.GetLastWin32Error());
    }

    public void Dispose()
    {
        Exception failure = null;
        for (int i = originals.Count - 1; i >= 0; i--)
        {
            uint information = Dacl;
            if (!SetUserObjectSecurity(originals[i].Item1, ref information, originals[i].Item2))
                failure = failure ?? new Win32Exception(Marshal.GetLastWin32Error());
        }
        originals.Clear();
        if (failure != null) throw failure;
    }

    [DllImport("user32.dll", SetLastError = true)] private static extern IntPtr GetProcessWindowStation();
    [DllImport("user32.dll", SetLastError = true)] private static extern IntPtr GetThreadDesktop(uint thread);
    [DllImport("kernel32.dll")] private static extern uint GetCurrentThreadId();
    [DllImport("user32.dll", SetLastError = true)] private static extern bool GetUserObjectSecurity(
        IntPtr handle, ref uint information, byte[] descriptor, uint length, out uint needed);
    [DllImport("user32.dll", SetLastError = true)] private static extern bool SetUserObjectSecurity(
        IntPtr handle, ref uint information, byte[] descriptor);
}
