using System;
using System.ComponentModel;
using System.Runtime.InteropServices;
using System.Security.Principal;
using System.Text;

public static class PairplayStandardUserProcess
{
    public static int Run(string executable, string arguments, string directory)
    {
        IntPtr level = IntPtr.Zero, token = IntPtr.Zero, environment = IntPtr.Zero;
        var process = new ProcessInformation();
        try
        {
            // SAFER normal-user keeps the interactive profile while removing administrator privileges.
            Check(SaferCreateLevel(1, 0x20000, 1, out level, IntPtr.Zero));
            Check(SaferComputeTokenFromLevel(level, IntPtr.Zero, out token, 0, IntPtr.Zero));
            var sid = new SecurityIdentifier("S-1-16-8192");
            byte[] sidBytes = new byte[sid.BinaryLength];
            sid.GetBinaryForm(sidBytes, 0);
            int labelSize = Marshal.SizeOf(typeof(MandatoryLabel));
            IntPtr buffer = Marshal.AllocHGlobal(labelSize + sidBytes.Length);
            try
            {
                IntPtr sidPointer = IntPtr.Add(buffer, labelSize);
                Marshal.Copy(sidBytes, 0, sidPointer, sidBytes.Length);
                Marshal.StructureToPtr(new MandatoryLabel { Sid = sidPointer, Attributes = 0x20 }, buffer, false);
                Check(SetTokenInformation(token, 25, buffer, labelSize + sidBytes.Length));
            }
            finally { Marshal.FreeHGlobal(buffer); }
            Check(CreateEnvironmentBlock(out environment, token, false));
            var startup = new StartupInformation { Size = Marshal.SizeOf(typeof(StartupInformation)) };
            Check(CreateProcessWithTokenW(token, 0, executable,
                new StringBuilder("\"" + executable + "\" " + arguments), 0x08000400,
                environment, directory, ref startup, out process));
            uint wait = WaitForSingleObject(process.Process, 300000);
            if (wait != 0)
            {
                TerminateProcess(process.Process, 1);
                throw new TimeoutException("The standard-user fixture did not finish in five minutes.");
            }
            uint code;
            Check(GetExitCodeProcess(process.Process, out code));
            return checked((int)code);
        }
        finally
        {
            if (process.Thread != IntPtr.Zero) CloseHandle(process.Thread);
            if (process.Process != IntPtr.Zero) CloseHandle(process.Process);
            if (environment != IntPtr.Zero) DestroyEnvironmentBlock(environment);
            if (token != IntPtr.Zero) CloseHandle(token);
            if (level != IntPtr.Zero) SaferCloseLevel(level);
        }
    }

    private static void Check(bool success) { if (!success) throw new Win32Exception(Marshal.GetLastWin32Error()); }
    [StructLayout(LayoutKind.Sequential)] private struct MandatoryLabel { public IntPtr Sid; public uint Attributes; }
    [StructLayout(LayoutKind.Sequential)] private struct ProcessInformation { public IntPtr Process, Thread; public uint Id, ThreadId; }
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)] private struct StartupInformation
    {
        public int Size;
        public string Reserved, Desktop, Title;
        public int X, Y, XSize, YSize, XCount, YCount, Fill, Flags;
        public short Show, ReservedSize;
        public IntPtr ReservedData, Input, Output, Error;
    }
    [DllImport("advapi32.dll", SetLastError = true)] private static extern bool SaferCreateLevel(uint scope, uint level, uint flags, out IntPtr handle, IntPtr reserved);
    [DllImport("advapi32.dll", SetLastError = true)] private static extern bool SaferComputeTokenFromLevel(IntPtr level, IntPtr input, out IntPtr token, uint flags, IntPtr reserved);
    [DllImport("advapi32.dll")] private static extern bool SaferCloseLevel(IntPtr level);
    [DllImport("advapi32.dll", SetLastError = true)] private static extern bool SetTokenInformation(IntPtr token, int information, IntPtr buffer, int length);
    [DllImport("userenv.dll", SetLastError = true)] private static extern bool CreateEnvironmentBlock(out IntPtr environment, IntPtr token, bool inherit);
    [DllImport("userenv.dll")] private static extern bool DestroyEnvironmentBlock(IntPtr environment);
    [DllImport("advapi32.dll", CharSet = CharSet.Unicode, SetLastError = true)] private static extern bool CreateProcessWithTokenW(IntPtr token, uint logonFlags, string application, StringBuilder command, uint flags, IntPtr environment, string directory, ref StartupInformation startup, out ProcessInformation process);
    [DllImport("kernel32.dll", SetLastError = true)] private static extern uint WaitForSingleObject(IntPtr handle, uint timeout);
    [DllImport("kernel32.dll", SetLastError = true)] private static extern bool GetExitCodeProcess(IntPtr process, out uint code);
    [DllImport("kernel32.dll")] private static extern bool TerminateProcess(IntPtr process, uint code);
    [DllImport("kernel32.dll")] private static extern bool CloseHandle(IntPtr handle);
}
