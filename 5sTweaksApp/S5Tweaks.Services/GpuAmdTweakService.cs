using System;
using System.Linq;
using Microsoft.Win32;

namespace S5Tweaks.Services;

public static class GpuAmdTweakService
{
    const string GpuClassBase = @"SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}";

    public static int ApplyRegistryTweaks()
    {
        var count = 0;
        using var baseKey = Registry.LocalMachine.OpenSubKey(GpuClassBase);
        if (baseKey == null) return 0;

        foreach (var subName in baseKey.GetSubKeyNames())
        {
            if (!subName.All(char.IsDigit)) continue;
            using var gpu = baseKey.OpenSubKey(subName, writable: true);
            if (gpu == null) continue;

            try
            {
                gpu.SetValue("EnableUlps", 0, RegistryValueKind.DWord);
                count++;
            }
            catch { /* adapter may be read-only */ }

            using var umd = gpu.CreateSubKey("UMD");
            if (umd == null) continue;
            try
            {
                umd.SetValue("Tessellation_OPTION", new byte[] { 0x32, 0x00 }, RegistryValueKind.Binary);
                umd.SetValue("Tessellation", new byte[] { 0x31, 0x00 }, RegistryValueKind.Binary);
                umd.SetValue("TFQ", new byte[] { 0x32, 0x00 }, RegistryValueKind.Binary);
                count += 3;
            }
            catch { }
        }
        return count;
    }
}
