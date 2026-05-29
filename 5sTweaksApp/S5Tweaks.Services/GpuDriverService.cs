using System;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Management;
using System.Text;
using System.Threading.Tasks;
using S5Tweaks.Models;

namespace S5Tweaks.Services;

public sealed class GpuDriverInfo
{
	public string GpuName { get; init; } = "";
	public string Vendor { get; init; } = "";
	public string DriverVersion { get; init; } = "";
	public string DriverDate { get; init; } = "";
}

public sealed class GpuDriverService
{
	public GpuDriverInfo QueryPrimaryGpu()
	{
		try
		{
			using ManagementObjectSearcher searcher = new("SELECT Name, DriverVersion, DriverDate FROM Win32_VideoController");
			string bestName = "";
			string version = "";
			string date = "";
			ulong bestRam = 0;
			foreach (ManagementBaseObject obj in searcher.Get())
			{
				if (obj is not ManagementObject mo)
				{
					continue;
				}
				using (mo)
				{
					string name = mo["Name"]?.ToString() ?? "";
					if (name.Contains("Microsoft Basic", StringComparison.OrdinalIgnoreCase))
					{
						continue;
					}
					ulong ram = Convert.ToUInt64(mo["AdapterRAM"] ?? 0UL);
					if (ram >= bestRam)
					{
						bestRam = ram;
						bestName = name;
						version = FormatDriverVersion(mo["DriverVersion"]?.ToString());
						date = FormatDriverDate(mo["DriverDate"]?.ToString());
					}
				}
			}
			if (!string.IsNullOrEmpty(bestName))
			{
				return new GpuDriverInfo
				{
					GpuName = bestName,
					Vendor = DetectVendor(bestName),
					DriverVersion = version,
					DriverDate = date
				};
			}
		}
		catch
		{
		}
		return new GpuDriverInfo();
	}

	public static string? ResolveNvCleanstallPath()
	{
		string[] candidates =
		{
			AppPaths.NvCleanstallExe,
			Path.Combine(AppPaths.AppRoot, "Assets", "Tools", "NVCleanstall_1.16.0.exe"),
			Path.Combine(AppContext.BaseDirectory, "Assets", "Tools", "NVCleanstall_1.16.0.exe")
		};
		foreach (string path in candidates)
		{
			if (File.Exists(path))
			{
				return path;
			}
		}
		return null;
	}

	public bool LaunchNvCleanstall()
	{
		string? path = ResolveNvCleanstallPath();
		if (path == null)
		{
			return false;
		}
		Process.Start(new ProcessStartInfo(path) { UseShellExecute = true });
		return true;
	}

	public GpuDriverInfo GetForProfile(SystemProfile? profile)
	{
		GpuDriverInfo gpu = QueryPrimaryGpu();
		if (profile == null || string.IsNullOrWhiteSpace(profile.GpuName))
		{
			return gpu;
		}
		return new GpuDriverInfo
		{
			GpuName = profile.GpuName,
			Vendor = profile.GpuVendor,
			DriverVersion = string.IsNullOrWhiteSpace(profile.GpuDriverVersion) ? gpu.DriverVersion : profile.GpuDriverVersion,
			DriverDate = profile.GpuDriverDate
		};
	}

	public string BuildUpgradeGuide(SystemProfile? profile)
	{
		GpuDriverInfo gpu = GetForProfile(profile);
		bool nvidia = gpu.Vendor.Contains("NVIDIA", StringComparison.OrdinalIgnoreCase);
		bool amd = gpu.Vendor.Contains("AMD", StringComparison.OrdinalIgnoreCase);
		return BuildUpgradeGuideText(gpu, profile, nvidia, amd);
	}

	public async Task<bool> TryWingetUpgradeNvidiaAsync()
	{
		try
		{
			ProcessStartInfo psi = new()
			{
				FileName = "winget",
				Arguments = "upgrade --id NVIDIA.GeForceExperience -e --accept-package-agreements --accept-source-agreements",
				UseShellExecute = false,
				CreateNoWindow = true,
				RedirectStandardOutput = true,
				RedirectStandardError = true
			};
			using Process? proc = Process.Start(psi);
			if (proc == null)
			{
				return false;
			}
			await proc.WaitForExitAsync().ConfigureAwait(false);
			return proc.ExitCode == 0;
		}
		catch
		{
			return false;
		}
	}

	public static void OpenNvidiaDownloadPage(string gpuName)
	{
		Process.Start(new ProcessStartInfo("https://www.nvidia.com/Download/index.aspx") { UseShellExecute = true });
	}

	private static string BuildUpgradeGuideText(GpuDriverInfo gpu, SystemProfile? profile, bool nvidia, bool amd)
	{
		StringBuilder sb = new();
		sb.AppendLine("YOUR GPU (from this PC scan)");
		sb.AppendLine("────────────────────────────");
		sb.AppendLine("GPU: " + (string.IsNullOrWhiteSpace(gpu.GpuName) ? "Unknown" : gpu.GpuName));
		if (!string.IsNullOrWhiteSpace(gpu.DriverVersion))
		{
			sb.AppendLine("Installed driver: " + gpu.DriverVersion + (string.IsNullOrWhiteSpace(gpu.DriverDate) ? "" : " (" + gpu.DriverDate + ")"));
		}
		if (profile != null)
		{
			sb.AppendLine("PC: " + profile.Hostname + " · " + profile.WindowsBuildLabel);
			sb.AppendLine("CPU: " + profile.CpuName);
		}
		sb.AppendLine();
		if (nvidia)
		{
			bool hasNv = ResolveNvCleanstallPath() != null;
			sb.AppendLine("YES = Launch NVCleanstall (clean install, bundled in 5s Tweaks)");
			sb.AppendLine("NO = Open NVIDIA driver download in browser");
			sb.AppendLine();
			sb.AppendLine("In NVCleanstall for YOUR card:");
			sb.AppendLine("• Product: GeForce / RTX — match \"" + TrimGpu(gpu.GpuName) + "\"");
			sb.AppendLine("• Install type: Game Ready (gaming) or Studio if you edit video");
			sb.AppendLine("• Disable telemetry / GeForce Experience if you want minimal bloat");
			sb.AppendLine("• Reboot when finished");
			if (!hasNv)
			{
				sb.AppendLine();
				sb.AppendLine("⚠ NVCleanstall.exe missing from Assets\\Tools — use browser download.");
			}
		}
		else if (amd)
		{
			sb.AppendLine("OK = Open AMD driver download.");
			sb.AppendLine("Pick " + TrimGpu(gpu.GpuName) + " + Windows 10/11.");
			sb.AppendLine("Use Adrenalin → Gaming → Anti-Lag On, Chill Off when gaming.");
		}
		else
		{
			sb.AppendLine("OK = Open Intel driver center for your iGPU/dGPU.");
		}
		return sb.ToString();
	}

	private static string TrimGpu(string name)
	{
		if (name.Length <= 48)
		{
			return name;
		}
		return name.Substring(0, 45) + "…";
	}

	private static string FormatDriverVersion(string? raw)
	{
		if (string.IsNullOrWhiteSpace(raw))
		{
			return "";
		}
		if (raw.Length >= 8 && raw.All(char.IsDigit))
		{
			return $"{raw[..4]}.{raw.Substring(4, 2)}.{raw.Substring(6)}";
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
			return $"{raw.Substring(4, 2)}/{raw.Substring(6, 2)}/{raw.Substring(0, 4)}";
		}
		catch
		{
			return raw;
		}
	}

	private static string DetectVendor(string gpuName)
	{
		if (gpuName.Contains("NVIDIA", StringComparison.OrdinalIgnoreCase))
		{
			return "NVIDIA";
		}
		if (gpuName.Contains("AMD", StringComparison.OrdinalIgnoreCase) || gpuName.Contains("Radeon", StringComparison.OrdinalIgnoreCase))
		{
			return "AMD";
		}
		if (gpuName.Contains("Intel", StringComparison.OrdinalIgnoreCase))
		{
			return "Intel";
		}
		return "Other";
	}
}
