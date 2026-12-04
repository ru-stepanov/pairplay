using System;
using System.ComponentModel;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;

internal static class InstallVirtualDisplay
{
    private const string RootId = @"Root\MttVDD";
    private const string SoftwareId = "MttVDD";
    private const uint HardwareIdProperty = 1;
    private const int NoMoreItems = 259;
    private const int InvalidData = 13;
    private const int FileExists = 80;
    private const int InsufficientBuffer = 122;
    private static Guid displayClass = new Guid("4d36e968-e325-11ce-bfc1-08002be10318");
    private enum DeviceState { Absent, Healthy, Unhealthy }

    public static int Main(string[] args)
    {
        if (args.Length == 1 && args[0] == "--check")
        {
            Console.WriteLine("Existing virtual display state: " + ExistingDevice() + ".");
            return 0;
        }
        if (args.Length != 2) return 2;
        try
        {
            using (var log = new StreamWriter(args[1], false, new UTF8Encoding(true)))
            {
                log.AutoFlush = true;
                Console.SetOut(log);
                try { return Install(Path.GetFullPath(args[0])); }
                catch (Exception error)
                {
                    Console.WriteLine(error.Message);
                    return 1;
                }
            }
        }
        catch (IOException) { return 2; }
        catch (UnauthorizedAccessException) { return 2; }
    }

    private static DeviceState ExistingDevice()
    {
        IntPtr devices = GetClassDevices(ref displayClass, null, IntPtr.Zero, 0);
        Require(devices != new IntPtr(-1), "Read installed display devices");
        try
        {
            var state = DeviceState.Absent;
            for (uint index = 0; ; index++)
            {
                var device = DeviceInfo.Create();
                if (!EnumDevice(devices, index, ref device))
                {
                    int error = Marshal.GetLastWin32Error();
                    if (error == NoMoreItems) return state;
                    throw Win32("Enumerate display devices", error);
                }
                byte[] ids = new byte[4096];
                uint size;
                if (!GetProperty(devices, ref device, HardwareIdProperty, IntPtr.Zero, ids, (uint)ids.Length, out size))
                {
                    int error = Marshal.GetLastWin32Error();
                    if (error == InvalidData) continue;
                    if (error != InsufficientBuffer || size > 65536) throw Win32("Read display hardware ID", error);
                    ids = new byte[size];
                    Require(GetProperty(devices, ref device, HardwareIdProperty, IntPtr.Zero, ids, (uint)ids.Length, out size),
                        "Read display hardware ID");
                }
                foreach (string id in Encoding.Unicode.GetString(ids, 0, (int)size).Split('\0'))
                {
                    if (!StringComparer.OrdinalIgnoreCase.Equals(id, RootId) && !StringComparer.OrdinalIgnoreCase.Equals(id, SoftwareId))
                        continue;
                    if (IsStarted(device.DevInst)) return DeviceState.Healthy;
                    state = DeviceState.Unhealthy;
                }
            }
        }
        finally { DestroyDeviceList(devices); }
    }

    private static int Install(string inf)
    {
        var existing = ExistingDevice();
        if (existing == DeviceState.Healthy)
        {
            Console.WriteLine("An existing Virtual Display Driver device was preserved.");
            return 0;
        }
        if (existing == DeviceState.Unhealthy)
            throw new InvalidOperationException("An existing Virtual Display Driver device was preserved. Enable or repair it in Device Manager, then run setup again.");

        IntPtr devices = CreateDeviceList(ref displayClass, IntPtr.Zero);
        Require(devices != new IntPtr(-1), "Open display installation");
        var device = DeviceInfo.Create();
        bool registered = false;
        string stagedInf = null;
        try
        {
            const uint pathMedia = 1;
            const uint copyNoOverwrite = 8;
            var destination = new StringBuilder(1024);
            uint requiredSize;
            if (CopyDriver(inf, null, pathMedia, copyNoOverwrite, destination, (uint)destination.Capacity,
                out requiredSize, IntPtr.Zero))
                stagedInf = Path.GetFileName(destination.ToString());
            else
            {
                int error = Marshal.GetLastWin32Error();
                if (error != FileExists) throw Win32("Stage signed driver package", error);
            }

            if (ExistingDevice() != DeviceState.Absent)
                throw new InvalidOperationException("A virtual display appeared during setup. It was preserved. Run setup again.");

            const uint generateId = 1;
            Require(CreateDevice(devices, SoftwareId, ref displayClass, "Virtual Display Driver", IntPtr.Zero,
                generateId, ref device), "Create virtual display");
            byte[] hardwareIds = Encoding.Unicode.GetBytes(RootId + "\0\0");
            Require(SetProperty(devices, ref device, HardwareIdProperty, hardwareIds, (uint)hardwareIds.Length),
                "Set virtual display hardware identity");

            const uint registerDevice = 25;
            Require(CallInstaller(registerDevice, devices, ref device), "Register virtual display");
            registered = true;

            const uint forceSignedPackage = 1;
            const uint nonInteractive = 4;
            bool reboot;
            Require(UpdateDriver(IntPtr.Zero, RootId, inf, forceSignedPackage | nonInteractive, out reboot),
                "Bind signed driver to virtual display");
            if (!reboot)
            {
                for (int attempt = 0; attempt < 20 && !IsStarted(device.DevInst); attempt++) Thread.Sleep(250);
                if (!IsStarted(device.DevInst))
                    throw new InvalidOperationException("Windows installed the virtual display driver but did not start its device.");
            }
            Console.WriteLine("Virtual Display Driver installed.");
            return reboot ? 3010 : 0;
        }
        catch
        {
            const uint removeDevice = 5;
            if (registered && !CallInstaller(removeDevice, devices, ref device))
                Console.WriteLine(Win32("Rollback could not remove the newly created device", Marshal.GetLastWin32Error()).Message);
            if (!string.IsNullOrEmpty(stagedInf) && !UninstallDriver(stagedInf, 0, IntPtr.Zero))
                Console.WriteLine(Win32("Rollback could not remove newly staged package " + stagedInf, Marshal.GetLastWin32Error()).Message);
            throw;
        }
        finally { DestroyDeviceList(devices); }
    }

    private static void Require(bool succeeded, string action)
    {
        if (!succeeded) throw Win32(action, Marshal.GetLastWin32Error());
    }

    private static bool IsStarted(uint devInst)
    {
        const uint started = 8;
        const uint hasProblem = 0x400;
        uint status, problem;
        return GetDeviceStatus(out status, out problem, devInst, 0) == 0
            && (status & (started | hasProblem)) == started;
    }

    private static Exception Win32(string action, int error)
    {
        return new Win32Exception(error, action + " failed (" + error + "): " + new Win32Exception(error).Message);
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct DeviceInfo
    {
        public uint Size;
        public Guid Class;
        public uint DevInst;
        public UIntPtr Reserved;

        public static DeviceInfo Create() { return new DeviceInfo { Size = (uint)Marshal.SizeOf(typeof(DeviceInfo)) }; }
    }

    [DllImport("setupapi.dll", EntryPoint = "SetupDiGetClassDevsW", CharSet = CharSet.Unicode, ExactSpelling = true, SetLastError = true)]
    private static extern IntPtr GetClassDevices(ref Guid guid, string enumerator, IntPtr window, uint flags);
    [DllImport("setupapi.dll", EntryPoint = "SetupDiEnumDeviceInfo", SetLastError = true)]
    private static extern bool EnumDevice(IntPtr list, uint index, ref DeviceInfo device);
    [DllImport("setupapi.dll", EntryPoint = "SetupDiGetDeviceRegistryPropertyW", CharSet = CharSet.Unicode, ExactSpelling = true, SetLastError = true)]
    private static extern bool GetProperty(IntPtr list, ref DeviceInfo device, uint property, IntPtr type,
        [Out] byte[] value, uint size, out uint required);
    [DllImport("setupapi.dll", EntryPoint = "SetupDiCreateDeviceInfoList", SetLastError = true)]
    private static extern IntPtr CreateDeviceList(ref Guid guid, IntPtr window);
    [DllImport("setupapi.dll", EntryPoint = "SetupDiCreateDeviceInfoW", CharSet = CharSet.Unicode, ExactSpelling = true, SetLastError = true)]
    private static extern bool CreateDevice(IntPtr list, string id, ref Guid guid, string description, IntPtr window,
        uint flags, ref DeviceInfo device);
    [DllImport("setupapi.dll", EntryPoint = "SetupDiSetDeviceRegistryPropertyW", CharSet = CharSet.Unicode, ExactSpelling = true, SetLastError = true)]
    private static extern bool SetProperty(IntPtr list, ref DeviceInfo device, uint property, byte[] value, uint size);
    [DllImport("setupapi.dll", EntryPoint = "SetupDiCallClassInstaller", SetLastError = true)]
    private static extern bool CallInstaller(uint function, IntPtr list, ref DeviceInfo device);
    [DllImport("setupapi.dll", EntryPoint = "SetupDiDestroyDeviceInfoList")]
    private static extern bool DestroyDeviceList(IntPtr list);
    [DllImport("setupapi.dll", EntryPoint = "SetupCopyOEMInfW", CharSet = CharSet.Unicode, ExactSpelling = true, SetLastError = true)]
    private static extern bool CopyDriver(string inf, string media, uint mediaType, uint flags, StringBuilder destination,
        uint capacity, out uint required, IntPtr filePart);
    [DllImport("setupapi.dll", EntryPoint = "SetupUninstallOEMInfW", CharSet = CharSet.Unicode, ExactSpelling = true, SetLastError = true)]
    private static extern bool UninstallDriver(string inf, uint flags, IntPtr reserved);
    [DllImport("newdev.dll", EntryPoint = "UpdateDriverForPlugAndPlayDevicesW", CharSet = CharSet.Unicode,
        ExactSpelling = true, SetLastError = true)]
    private static extern bool UpdateDriver(IntPtr window, string hardwareId, string inf, uint flags, out bool reboot);
    [DllImport("cfgmgr32.dll", EntryPoint = "CM_Get_DevNode_Status")]
    private static extern uint GetDeviceStatus(out uint status, out uint problem, uint devInst, uint flags);
}
