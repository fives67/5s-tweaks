using System;
using Microsoft.Win32;

namespace S5Tweaks.Services;

public sealed class WindowsVersionService
{
	public WindowsVersionInfo Detect(string? osCaption = null, int osBuildFromWmi = 0, string? kernelVersion = null)
	{
		WindowsVersionInfo windowsVersionInfo = new WindowsVersionInfo
		{
			OsCaption = (osCaption ?? "Windows"),
			KernelVersion = (kernelVersion ?? ""),
			Build = osBuildFromWmi
		};
		try
		{
			using RegistryKey registryKey = Registry.LocalMachine.OpenSubKey("SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion");
			if (registryKey != null)
			{
				windowsVersionInfo.ProductName = registryKey.GetValue("ProductName")?.ToString()?.Trim() ?? "";
				windowsVersionInfo.DisplayVersion = registryKey.GetValue("DisplayVersion")?.ToString()?.Trim() ?? "";
				windowsVersionInfo.EditionId = registryKey.GetValue("EditionID")?.ToString()?.Trim() ?? "";
				windowsVersionInfo.BuildLabEx = registryKey.GetValue("BuildLabEx")?.ToString()?.Trim() ?? "";
				if (int.TryParse(registryKey.GetValue("CurrentBuild")?.ToString() ?? registryKey.GetValue("CurrentBuildNumber")?.ToString() ?? "0", out var result) && result > 0)
				{
					windowsVersionInfo.Build = result;
				}
				windowsVersionInfo.Ubr = Convert.ToInt32(registryKey.GetValue("UBR") ?? ((object)0));
			}
		}
		catch
		{
		}
		if (windowsVersionInfo.Build <= 0 && osBuildFromWmi > 0)
		{
			windowsVersionInfo.Build = osBuildFromWmi;
		}
		if (string.IsNullOrWhiteSpace(windowsVersionInfo.DisplayVersion))
		{
			windowsVersionInfo.DisplayVersion = InferDisplayVersionFromBuild(windowsVersionInfo.Build);
		}
		windowsVersionInfo.IsWin11 = windowsVersionInfo.Build >= 22000;
		windowsVersionInfo.BuildProfileLabel = ResolveProfileLabel(windowsVersionInfo);
		windowsVersionInfo.FullLabel = BuildFullLabel(windowsVersionInfo);
		return windowsVersionInfo;
	}

	public static string InferDisplayVersionFromBuild(int build)
	{
		if (build >= 22000)
		{
			if (build >= 26100)
			{
				if (build >= 26200)
				{
					return "25H2";
				}
				return "24H2";
			}
			if (build >= 22631)
			{
				return "23H2";
			}
			return "22H2";
		}
		if (build >= 19045)
		{
			return "22H2";
		}
		return "";
	}

	private static string ResolveProfileLabel(WindowsVersionInfo info)
	{
		string text = info.DisplayVersion.Trim().ToUpperInvariant();
		switch (text)
		{
		case "25H2":
			return "Windows 11 25H2";
		case "24H2":
			return "Windows 11 24H2";
		case "23H2":
			return "Windows 11 23H2";
		case "22H2":
			if (info.IsWin11)
			{
				return "Windows 11 22H2";
			}
			break;
		}
		if (text == "22H2")
		{
			return "Windows 10 22H2";
		}
		if (info.Build >= 26200)
		{
			return "Windows 11 25H2";
		}
		if (info.Build >= 26100)
		{
			return "Windows 11 24H2";
		}
		if (info.Build >= 22631)
		{
			return "Windows 11 23H2";
		}
		if (info.Build >= 22000)
		{
			return "Windows 11 21H2–22H2";
		}
		if (info.Build >= 19041)
		{
			return "Windows 10 2004+";
		}
		if (!info.IsWin11)
		{
			return "Windows 10";
		}
		return "Windows 11";
	}

	private static string BuildFullLabel(WindowsVersionInfo info)
	{
		string value = ((!string.IsNullOrWhiteSpace(info.ProductName)) ? info.ProductName : (info.IsWin11 ? "Windows 11" : "Windows 10"));
		string value2 = (string.IsNullOrWhiteSpace(info.DisplayVersion) ? "" : (" " + info.DisplayVersion));
		string value3 = (string.IsNullOrWhiteSpace(info.EditionId) ? "" : (" · " + info.EditionId));
		string value4 = (string.IsNullOrWhiteSpace(info.BuildLabEx) ? "" : (" · " + info.BuildLabEx));
		return $"{value}{value2} · Build {info.Build}.{info.Ubr}{value3}{value4}";
	}
}
