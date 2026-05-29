using System;
using System.IO;
using System.Linq;
using System.Management;
using System.Text.Json;
using S5Tweaks.Models;

namespace S5Tweaks.Services;

public sealed class SystemScanService
{
	public SystemProfile Scan()
	{
		SystemProfile systemProfile = new SystemProfile();
		try
		{
			using ManagementObjectSearcher managementObjectSearcher = new ManagementObjectSearcher("SELECT * FROM Win32_ComputerSystem");
			foreach (ManagementObject item in managementObjectSearcher.Get())
			{
				using ManagementObject managementObject = item;
				systemProfile.Hostname = Environment.MachineName;
				systemProfile.Manufacturer = managementObject["Manufacturer"]?.ToString()?.Trim() ?? "";
				systemProfile.Model = managementObject["Model"]?.ToString()?.Trim() ?? "";
				ulong num = Convert.ToUInt64(managementObject["TotalPhysicalMemory"] ?? ((object)0uL));
				systemProfile.RamGb = Math.Round((double)num / 1024.0 / 1024.0 / 1024.0, 1);
				int num2 = Convert.ToInt32(managementObject["PCSystemType"] ?? ((object)0));
				systemProfile.IsLaptop = num2 == 2;
			}
			using ManagementObjectSearcher managementObjectSearcher2 = new ManagementObjectSearcher("SELECT ChassisTypes FROM Win32_SystemEnclosure");
			foreach (ManagementObject item2 in managementObjectSearcher2.Get())
			{
				using ManagementObject managementObject2 = item2;
				if (managementObject2["ChassisTypes"] is ushort[] source && source.Any((ushort t) => ((uint)(t - 8) <= 2u || t == 14) ? true : false))
				{
					systemProfile.IsLaptop = true;
				}
			}
			using ManagementObjectSearcher managementObjectSearcher3 = new ManagementObjectSearcher("SELECT * FROM Win32_Battery");
			if (managementObjectSearcher3.Get().Count > 0)
			{
				systemProfile.IsLaptop = true;
			}
			using ManagementObjectSearcher managementObjectSearcher4 = new ManagementObjectSearcher("SELECT * FROM Win32_Processor");
			using (ManagementObjectCollection.ManagementObjectEnumerator cpuEnum = managementObjectSearcher4.Get().GetEnumerator())
			{
				if (cpuEnum.MoveNext())
				{
					using ManagementObject managementObject3 = (ManagementObject)cpuEnum.Current;
					systemProfile.CpuName = (managementObject3["Name"]?.ToString() ?? "CPU").Trim();
					systemProfile.Cores = Convert.ToInt32(managementObject3["NumberOfCores"] ?? ((object)0));
					systemProfile.Threads = Convert.ToInt32(managementObject3["NumberOfLogicalProcessors"] ?? ((object)0));
				}
			}
			using ManagementObjectSearcher managementObjectSearcher5 = new ManagementObjectSearcher("SELECT * FROM Win32_VideoController");
			string text = null;
			ulong num3 = 0uL;
			string gpuDriverVer = "";
			string gpuDriverDate = "";
			foreach (ManagementObject item3 in managementObjectSearcher5.Get())
			{
				using ManagementObject managementObject4 = item3;
				string text2 = managementObject4["Name"]?.ToString() ?? "";
				if (!text2.Contains("Microsoft Basic", StringComparison.OrdinalIgnoreCase))
				{
					ulong num4 = Convert.ToUInt64(managementObject4["AdapterRAM"] ?? ((object)0uL));
					if (num4 >= num3)
					{
						num3 = num4;
						text = text2;
						gpuDriverVer = FormatDriverVersion(managementObject4["DriverVersion"]?.ToString());
						gpuDriverDate = FormatDriverDate(managementObject4["DriverDate"]?.ToString());
					}
				}
			}
			systemProfile.GpuName = text ?? "Unknown GPU";
			systemProfile.GpuVendor = DetectVendor(systemProfile.GpuName);
			systemProfile.GpuDriverVersion = gpuDriverVer;
			systemProfile.GpuDriverDate = gpuDriverDate;
			using ManagementObjectSearcher managementObjectSearcher6 = new ManagementObjectSearcher("SELECT * FROM Win32_OperatingSystem");
			foreach (ManagementObject item4 in managementObjectSearcher6.Get())
			{
				using ManagementObject managementObject5 = item4;
				systemProfile.OsName = managementObject5["Caption"]?.ToString() ?? "Windows";
				systemProfile.OsBuild = Convert.ToInt32(managementObject5["BuildNumber"] ?? ((object)0));
				systemProfile.KernelVersion = managementObject5["Version"]?.ToString()?.Trim() ?? "";
			}
			WindowsVersionInfo windowsVersionInfo = new WindowsVersionService().Detect(systemProfile.OsName, systemProfile.OsBuild, systemProfile.KernelVersion);
			systemProfile.DisplayVersion = windowsVersionInfo.DisplayVersion;
			systemProfile.WindowsEdition = windowsVersionInfo.EditionId;
			systemProfile.OsUbr = windowsVersionInfo.Ubr;
			systemProfile.OsBuild = ((windowsVersionInfo.Build > 0) ? windowsVersionInfo.Build : systemProfile.OsBuild);
			systemProfile.IsWin11 = windowsVersionInfo.IsWin11;
			systemProfile.OsFullLabel = windowsVersionInfo.FullLabel;
			systemProfile.WindowsBuildLabel = windowsVersionInfo.BuildProfileLabel;
			using ManagementObjectSearcher managementObjectSearcher7 = new ManagementObjectSearcher("SELECT * FROM Win32_BaseBoard");
			using (ManagementObjectCollection.ManagementObjectEnumerator boardEnum = managementObjectSearcher7.Get().GetEnumerator())
			{
				if (boardEnum.MoveNext())
				{
					using ManagementObject managementObject6 = (ManagementObject)boardEnum.Current;
					string text3 = managementObject6["Product"]?.ToString()?.Trim() ?? "";
					string text4 = managementObject6["Manufacturer"]?.ToString()?.Trim() ?? "";
					systemProfile.Motherboard = (string.IsNullOrEmpty(text4) ? text3 : (text4 + " " + text3).Trim());
				}
			}
			using ManagementObjectSearcher managementObjectSearcher8 = new ManagementObjectSearcher("SELECT * FROM Win32_BIOS");
			using ManagementObjectCollection.ManagementObjectEnumerator managementObjectEnumerator = managementObjectSearcher8.Get().GetEnumerator();
			if (managementObjectEnumerator.MoveNext())
			{
				using ManagementObject managementObject7 = (ManagementObject)managementObjectEnumerator.Current;
				systemProfile.BiosVendor = managementObject7["Manufacturer"]?.ToString()?.Trim() ?? "";
				systemProfile.BiosVersion = managementObject7["SMBIOSBIOSVersion"]?.ToString()?.Trim() ?? "";
			}
		}
		catch (Exception ex)
		{
			systemProfile.OsName = "Scan partial: " + ex.Message;
		}
		systemProfile.FormFactor = (systemProfile.IsLaptop ? "Laptop" : "Desktop");
		systemProfile.RecommendedPreset = (systemProfile.IsLaptop ? "LaptopPerformance" : "DesktopMaxFPS");
		systemProfile.HardwareTier = ClassifyTier(systemProfile.RamGb, systemProfile.Cores);
		if (string.IsNullOrEmpty(systemProfile.WindowsBuildLabel))
		{
			systemProfile.WindowsBuildLabel = new WindowsBuildTweakService().GetForSystem(systemProfile.OsBuild, systemProfile.DisplayVersion).Label;
		}
		systemProfile.SvcHostThresholdKb = ComputeSvcHostThreshold((int)Math.Ceiling(systemProfile.RamGb));
		systemProfile.SteamPath = FindSteamPath();
		systemProfile.SteamInstalled = !string.IsNullOrEmpty(systemProfile.SteamPath);
		return systemProfile;
	}

	private static int ComputeSvcHostThreshold(int ramGbCeil)
	{
		string path = Path.Combine(AppPaths.DataRoot, "svchost-threshold.json");
		if (!File.Exists(path))
		{
			return (int)((double)ramGbCeil * 2.0 * 1024.0 * 1024.0);
		}
		try
		{
			using JsonDocument jsonDocument = JsonDocument.Parse(File.ReadAllText(path));
			foreach (JsonElement item in jsonDocument.RootElement.GetProperty("thresholds").EnumerateArray())
			{
				double num = item.GetProperty("minGb").GetDouble();
				double num2 = item.GetProperty("maxGb").GetDouble();
				if ((double)ramGbCeil >= num && (double)ramGbCeil < num2)
				{
					return item.GetProperty("value").GetInt32();
				}
			}
		}
		catch
		{
		}
		return (int)((double)ramGbCeil * 2.0 * 1024.0 * 1024.0);
	}

	private static string? FindSteamPath()
	{
		string[] array = new string[2]
		{
			Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFilesX86), "Steam"),
			Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles), "Steam")
		};
		foreach (string text in array)
		{
			if (File.Exists(Path.Combine(text, "steam.exe")))
			{
				return text;
			}
		}
		return null;
	}

	private static string DetectVendor(string gpu)
	{
		if (gpu.Contains("NVIDIA", StringComparison.OrdinalIgnoreCase) || gpu.Contains("GeForce", StringComparison.OrdinalIgnoreCase) || gpu.Contains("RTX", StringComparison.OrdinalIgnoreCase))
		{
			return "NVIDIA";
		}
		if (gpu.Contains("AMD", StringComparison.OrdinalIgnoreCase) || gpu.Contains("Radeon", StringComparison.OrdinalIgnoreCase))
		{
			return "AMD";
		}
		if (gpu.Contains("Intel", StringComparison.OrdinalIgnoreCase))
		{
			return "Intel";
		}
		return "Generic";
	}

	private static string FormatDriverVersion(string? raw)
	{
		if (string.IsNullOrWhiteSpace(raw))
		{
			return "";
		}
		if (raw.Length >= 8 && raw.All(char.IsDigit))
		{
			return raw[..4] + "." + raw.Substring(4, 2) + "." + raw.Substring(6);
		}
		return raw;
	}

	private static string FormatDriverDate(string? raw)
	{
		if (string.IsNullOrWhiteSpace(raw) || raw.Length < 8)
		{
			return "";
		}
		try
		{
			return raw.Substring(4, 2) + "/" + raw.Substring(6, 2) + "/" + raw.Substring(0, 4);
		}
		catch
		{
			return raw;
		}
	}

	private static string ClassifyTier(double ramGb, int cores)
	{
		double num = ramGb + (double)(cores * 2);
		if (num < 20.0)
		{
			return "Low-end";
		}
		if (num >= 40.0)
		{
			return "High-end";
		}
		return "Mid-range";
	}
}
